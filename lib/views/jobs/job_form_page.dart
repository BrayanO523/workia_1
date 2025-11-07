import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';

/// Form page for creating a new job or editing an existing one.
/// When [job] is null a new job is added; otherwise the existing
/// job is updated.  The form collects title, client, start and
/// end dates and status.
class JobFormPage extends StatefulWidget {
  const JobFormPage({
    super.key,
    this.job,
    required this.role,
  });
  final Job? job;
  /// Rol del usuario que edita o crea el trabajo.  Esto se utiliza
  /// para determinar si puede ver o editar campos como el costo y
  /// para ajustar la interfaz.
  final String role;

  @override
  State<JobFormPage> createState() => _JobFormPageState();
}

class _JobFormPageState extends State<JobFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _locationController;
  late TextEditingController _latController;
  late TextEditingController _lngController;
  // Controller for the job cost.  This allows the user to specify
  // how much the job will earn once completed.  A cost of 0 is
  // interpreted as zero revenue.
  late TextEditingController _costController;
  DateTime? _startDate;
  DateTime? _endDate;
  String _status = 'Pendiente';

  // Lists to hold selected employees and clients for the job.  When
  // editing an existing job these lists are initialized from the
  // provided [Trabajo] instance.  Employees correspond to users with
  // perfilId "PERF_TEC" and are stored by their nombre.  Clients
  // correspond to the nombre of the [Cliente] entity.  At save time
  // these lists are assigned to the job’s empleadosAsignados y
  // clientesAsignados properties.
  List<String> _selectedEmployees = [];
  List<String> _selectedClients = [];

  @override
  void initState() {
    super.initState();
    final j = widget.job;
    _titleController = TextEditingController(text: j?.titulo ?? '');
    _locationController =
        TextEditingController(text: j?.ubicacion ?? '');
    final latVal = j?.latitud;
    final lngVal = j?.longitud;
    _latController =
        TextEditingController(text: latVal != null ? latVal.toString() : '');
    _lngController =
        TextEditingController(text: lngVal != null ? lngVal.toString() : '');
    _startDate = j?.fechaInicio;
    _endDate = j?.fechaFin;
    _status = j?.estado ?? 'Pendiente';
    _costController = TextEditingController(
        text: j?.costo != null ? j!.costo.toString() : '');

    // Initialize selected employees and clients from the job if
    // provided.  If no clients are specified in the job (legacy
    // support) fall back to the single cliente field.
    _selectedEmployees = List<String>.from(j?.empleadosAsignados ?? []);
    if (j != null) {
      if (j.clientesAsignados.isNotEmpty) {
        _selectedClients = List<String>.from(j.clientesAsignados);
      } else {
        _selectedClients = [j.cliente];
      }
    }

    // Ensure users and clients are loaded after the first frame.  This
    // will populate the lists used for multi‑select dialogs without
    // triggering setState in build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final usuariosVM = context.read<UsuariosViewModel>();
      if (usuariosVM.usuarios.isEmpty) {
        usuariosVM.cargarUsuarios();
      }
      final clientesVM = context.read<ClientesViewModel>();
      if (clientesVM.clientes.isEmpty) {
        clientesVM.cargarClientes();
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _costController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleccione las fechas de inicio y fin')),
      );
      return;
    }
    // Parse latitude/longitude from the text fields.  If parsing
    // fails or the field is empty the value will remain null.
    double? lat;
    double? lng;
    final latStr = _latController.text.trim();
    if (latStr.isNotEmpty) {
      lat = double.tryParse(latStr);
    }
    final lngStr = _lngController.text.trim();
    if (lngStr.isNotEmpty) {
      lng = double.tryParse(lngStr);
    }
    // Parse cost from the cost controller.  If parsing fails set to zero.
    double costo = 0.0;
    final costStr = _costController.text.trim();
    if (costStr.isNotEmpty) {
      final costParsed = double.tryParse(costStr);
      if (costParsed != null) {
        costo = costParsed;
      }
    }
    // Use the first selected client as the primary cliente field for
    // backward compatibility.  The full list of clients is stored
    // separately in clientesAsignados.  If no clients were selected
    // assign an empty string as cliente.
    final primaryClient = _selectedClients.isNotEmpty
        ? _selectedClients.first
        : '';
    final nuevoTrabajo = Trabajo(
      id: widget.job?.id ?? '',
      titulo: _titleController.text.trim(),
      cliente: primaryClient,
      fechaInicio: _startDate!,
      fechaFin: _endDate!,
      estado: _status,
      ubicacion: _locationController.text.trim().isEmpty
          ? null
          : _locationController.text.trim(),
      latitud: lat,
      longitud: lng,
      costo: costo,
      empleadosAsignados: _selectedEmployees,
      clientesAsignados: _selectedClients,
    );
    final viewModel = context.read<TrabajosViewModel>();
    if (widget.job == null) {
      viewModel.agregar(nuevoTrabajo);
    } else {
      viewModel.actualizar(nuevoTrabajo);
    }
    Navigator.of(context).pop();
  }

  /// Opens a dialog allowing the user to select one or more
  /// technicians (employees) for this job.  Only users with the
  /// role of technician (perfilId = 'PERF_TEC') are shown.  The
  /// selection is saved to [_selectedEmployees] when confirmed.
  Future<void> _selectEmployees() async {
    final usuariosVM = context.read<UsuariosViewModel>();
    final tecnicos = usuariosVM.usuarios
        .where((u) => u.perfilId == 'PERF_TEC')
        .toList();
    var tempSelected = List<String>.from(_selectedEmployees);
    String search = '';
    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final filtered = tecnicos
                .where((u) =>
                    u.nombre
                        .toLowerCase()
                        .contains(search.toLowerCase()))
                .toList();
            return AlertDialog(
              title: const Text('Seleccionar técnicos'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Campo de búsqueda para filtrar técnicos
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Buscar técnico',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) {
                        setStateDialog(() {
                          search = val;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final u in filtered)
                            CheckboxListTile(
                              value: tempSelected.contains(u.nombre),
                              title: Text(u.nombre),
                              onChanged: (checked) {
                                setStateDialog(() {
                                  if (checked == true) {
                                    if (!tempSelected.contains(u.nombre)) {
                                      tempSelected.add(u.nombre);
                                    }
                                  } else {
                                    tempSelected.remove(u.nombre);
                                  }
                                  // Forzar reconstrucción clonando la lista
                                  tempSelected = List<String>.from(tempSelected);
                                });
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _selectedEmployees = List<String>.from(tempSelected);
                    });
                    Navigator.of(context).pop();
                  },
                  child: const Text('Aceptar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Opens a dialog allowing the user to select one or more clients
  /// for this job.  The clients are loaded from the [ClientesViewModel].
  /// The selection is saved to [_selectedClients] when confirmed.
  Future<void> _selectClients() async {
    final clientesVM = context.read<ClientesViewModel>();
    final listaClientes = clientesVM.clientes;
    var tempSelected = List<String>.from(_selectedClients);
    String search = '';
    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final filtered = listaClientes
                .where((c) => c.nombre
                    .toLowerCase()
                    .contains(search.toLowerCase()))
                .toList();
            return AlertDialog(
              title: const Text('Seleccionar clientes'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Buscar cliente',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) {
                        setStateDialog(() {
                          search = val;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final c in filtered)
                            CheckboxListTile(
                              value: tempSelected.contains(c.nombre),
                              title: Text(c.nombre),
                              onChanged: (checked) {
                                setStateDialog(() {
                                  if (checked == true) {
                                    if (!tempSelected.contains(c.nombre)) {
                                      tempSelected.add(c.nombre);
                                    }
                                  } else {
                                    tempSelected.remove(c.nombre);
                                  }
                                  tempSelected = List<String>.from(tempSelected);
                                });
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _selectedClients = List<String>.from(tempSelected);
                    });
                    Navigator.of(context).pop();
                  },
                  child: const Text('Aceptar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 2),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate ?? DateTime.now(),
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 2),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.job != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar trabajo' : 'Nuevo trabajo'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Título',
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (value) => value == null || value.trim().isEmpty
                          ? 'Requerido'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    // Multi‑select field for clients.  Shows the list of
                    // selected clients or a placeholder.  Tapping opens a
                    // dialog to choose clients.
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Clientes asignados'),
                      subtitle: Text(
                        _selectedClients.isEmpty
                            ? 'Ninguno'
                            : _selectedClients.join(', '),
                      ),
                      trailing: const Icon(Icons.people),
                      onTap: _selectClients,
                    ),
                    const SizedBox(height: 12),
                    // Location and coordinate fields: allow the user to enter a
                    // human‑readable location description and optional latitude
                    // and longitude.
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Ubicación (nombre, dirección, etc.)',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _latController,
                      decoration: const InputDecoration(
                        labelText: 'Latitud (opcional)',
                        prefixIcon: Icon(Icons.my_location_outlined),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _lngController,
                      decoration: const InputDecoration(
                        labelText: 'Longitud (opcional)',
                        prefixIcon: Icon(Icons.my_location),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Campo para ingresar el costo del trabajo.  Este campo
                    // sólo se muestra si el usuario no es un técnico.
                    if (widget.role != 'PERF_TEC') ...[
                      TextFormField(
                        controller: _costController,
                        decoration: const InputDecoration(
                          labelText: 'Costo (ingreso) del trabajo',
                          prefixIcon: Icon(Icons.attach_money),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    GestureDetector(
                      onTap: _pickStartDate,
                      child: AbsorbPointer(
                        child: TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Fecha de inicio',
                            suffixIcon: Icon(Icons.calendar_today),
                            prefixIcon: Icon(Icons.play_arrow),
                          ),
                          controller: TextEditingController(
                            text: _startDate == null
                                ? ''
                                : '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _pickEndDate,
                      child: AbsorbPointer(
                        child: TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Fecha de fin',
                            suffixIcon: Icon(Icons.calendar_today),
                            prefixIcon: Icon(Icons.stop),
                          ),
                          controller: TextEditingController(
                            text: _endDate == null
                                ? ''
                                : '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _status,
                      decoration: const InputDecoration(
                        labelText: 'Estado',
                        prefixIcon: Icon(Icons.flag),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'Pendiente', child: Text('Pendiente')),
                        DropdownMenuItem(
                            value: 'En Progreso',
                            child: Text('En Progreso')),
                        DropdownMenuItem(
                            value: 'Completo', child: Text('Completo')),
                        DropdownMenuItem(
                            value: 'Cancelado', child: Text('Cancelado')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _status = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    // Multi‑select field for technicians.  Shows selected
                    // employee names or a placeholder.
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Técnicos asignados'),
                      subtitle: Text(
                        _selectedEmployees.isEmpty
                            ? 'Ninguno'
                            : _selectedEmployees.join(', '),
                      ),
                      trailing: const Icon(Icons.engineering),
                      onTap: _selectEmployees,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.save),
                        label: const Text('Guardar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}