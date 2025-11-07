import 'package:flutter/material.dart';

import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/widgets/mini_map.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/views/jobs/job_form_page.dart';
import 'package:anubis_gpt_logo/views/jobs/job_detail_page.dart';
// Importar el viewmodel y modelo de problemas para mostrar
// y registrar incidencias desde el icono de notificaciones.
import 'package:anubis_gpt_logo/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:anubis_gpt_logo/models/problem.dart';
// Importar viewmodels de trabajos y gastos para poder asociar
// problemas a entidades específicas.  Estos se utilizan en el
// formulario de reporte de problemas para seleccionar un trabajo
// o gasto relacionado.
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/gastos_viewmodel.dart';
// Importar la página de problemas para navegar desde el icono
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';

/// Esta página muestra la lista de trabajos asignados al técnico actual.
/// Los datos se obtienen del controlador global de trabajos
/// [ControladoresApp.trabajos], lo que garantiza que la información
/// persista entre páginas.  El modelo [Trabajo] importado del paquete
/// representa cada servicio asignado.

/// Displays a list of the technician’s assigned jobs.  Each job
/// includes its title, client, date range and status.  This
/// implementation is static; in a full app the data would come
/// from a remote source such as Firestore.
/// Displays and manages a list of the technician’s assigned jobs.
/// Users can add new jobs via a floating action button.  Jobs are
/// stored in memory for the current session only.
class MisTrabajosPage extends StatefulWidget {
  const MisTrabajosPage({
    super.key,
    required this.userName,
    required this.role,
  });
  final String userName;
  final String role;

  @override
  State<MisTrabajosPage> createState() => _MisTrabajosPageState();
}

class _MisTrabajosPageState extends State<MisTrabajosPage> {
  // Campo de búsqueda para filtrar los trabajos.
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    // Cargar trabajos asignados cuando se inicializa la página.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TrabajosViewModel>().cargarTrabajos();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Called whenever the text in the search field changes.  Performs
  /// a case‑insensitive match against the job title, client and
  /// location.  Updates [_filteredJobs] accordingly.
  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    // Delegar búsqueda al view model
    context.read<TrabajosViewModel>().buscar(query);
  }

  /// Abre un diálogo para agregar un nuevo trabajo.  Los datos
  /// introducidos se almacenan en el controlador global para que se
  /// reflejen en la agenda, reportes y otras vistas.

  /// Compute the initials of the current user's name.
  String _initials() {
    final parts = widget.userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    // Usar interpolación en lugar de concatenación con + para construir las iniciales.
    return ('${parts.first[0]}${parts.last[0]}').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis trabajos'),
          actions: [
            // Icono de notificaciones para ver y reportar problemas.
            IconButton(
              icon: const Icon(Icons.notifications),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProblemsPage(
                      userName: widget.userName,
                      role: widget.role,
                    ),
                  ),
                );
              },
            ),
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => UserSettingsPage(
                      userName: widget.userName,
                      role: widget.role,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Text(
                    _initials(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  labelText: 'Buscar trabajo',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Consumer<TrabajosViewModel>(
                  builder: (context, viewModel, child) {
                    // Filter jobs: technicians see only their assigned jobs,
                    // other roles see all jobs.
                    final allJobs = viewModel.trabajos;
                    final filteredJobs = widget.role == 'PERF_TEC'
                        ? allJobs
                            .where((t) =>
                                t.empleadosAsignados.contains(widget.userName))
                            .toList()
                        : allJobs;
                    return ListView.builder(
                      itemCount: filteredJobs.length,
                      itemBuilder: (context, index) {
                        final trabajo = filteredJobs[index];
                        return _JobAccordion(
                          trabajo: trabajo,
                          role: widget.role,
                          onTap: () async {
                            // Capturar el viewmodel antes de navegar
                            final trabajosVM = context.read<TrabajosViewModel>();
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => JobDetailPage(
                                  job: trabajo,
                                  role: widget.role,
                                  userName: widget.userName,
                                ),
                              ),
                            );
                            // Recargar trabajos usando el viewmodel capturado
                            await trabajosVM.cargarTrabajos();
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: widget.role == 'PERF_TEC'
            ? null
            : FloatingActionButton(
                onPressed: () async {
                  final trabajosVM = context.read<TrabajosViewModel>();
                  // Navigate to the job form page for a new job
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => JobFormPage(
                        job: null,
                        role: widget.role,
                      ),
                    ),
                  );
                  await trabajosVM.cargarTrabajos();
                },
                child: const Icon(Icons.add),
              ),
      ),
    );
  }

  // Este método quedó sin uso tras la refactorización.  Se conserva
  // únicamente como referencia y se ignora la advertencia de elemento
  // no utilizado.
  // ignore: unused_element
  void _showAddTrabajoDialog() {
    final titleController = TextEditingController();
    final clientController = TextEditingController();
    final locationController = TextEditingController();
    final latController = TextEditingController();
    final lngController = TextEditingController();
    final costoController = TextEditingController();
    DateTime? startDate;
    DateTime? endDate;
    String status = 'Pendiente';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              title: const Text('Nuevo Trabajo'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Título del trabajo',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: clientController,
                      decoration: const InputDecoration(
                        labelText: 'Cliente',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationController,
                      decoration: const InputDecoration(
                        labelText: 'Ubicación (nombre o dirección)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: latController,
                      decoration: const InputDecoration(
                        labelText: 'Latitud (opcional)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: lngController,
                      decoration: const InputDecoration(
                        labelText: 'Longitud (opcional)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Campo de costo del trabajo.  Permite indicar
                    // cuánto se cobrará por completar este servicio.
                    TextField(
                      controller: costoController,
                      decoration: const InputDecoration(
                        labelText: 'Costo (ingreso) del trabajo',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: false,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: startDate ?? DateTime.now(),
                          firstDate: DateTime(DateTime.now().year - 1),
                          lastDate: DateTime(DateTime.now().year + 2),
                        );
                        if (picked != null) {
                          setStateModal(() => startDate = picked);
                        }
                      },
                      child: AbsorbPointer(
                        child: TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Fecha de inicio',
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.calendar_today),
                          ),
                          controller: TextEditingController(
                            text: startDate == null
                                ? ''
                                : '${startDate!.day}/${startDate!.month}/${startDate!.year}',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: endDate ?? startDate ?? DateTime.now(),
                          firstDate: DateTime(DateTime.now().year - 1),
                          lastDate: DateTime(DateTime.now().year + 2),
                        );
                        if (picked != null) {
                          setStateModal(() => endDate = picked);
                        }
                      },
                      child: AbsorbPointer(
                        child: TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Fecha de fin',
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.calendar_today),
                          ),
                          controller: TextEditingController(
                            text: endDate == null
                                ? ''
                                : '${endDate!.day}/${endDate!.month}/${endDate!.year}',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(
                        labelText: 'Estado',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'Pendiente', child: Text('Pendiente')),
                        DropdownMenuItem(
                            value: 'En Progreso',
                            child: Text('En Progreso')),
                        DropdownMenuItem(
                            value: 'Completo', child: Text('Completo')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setStateModal(() => status = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final title = titleController.text.trim();
                    final client = clientController.text.trim();
                    if (title.isNotEmpty &&
                        client.isNotEmpty &&
                        startDate != null &&
                        endDate != null) {
                      final String locText = locationController.text.trim();
                      final String latText = latController.text.trim();
                      final String lngText = lngController.text.trim();
                      final double? latValue =
                          latText.isNotEmpty ? double.tryParse(latText) : null;
                      final double? lngValue =
                          lngText.isNotEmpty ? double.tryParse(lngText) : null;
                      // Crear el nuevo trabajo y agregarlo al
                      // controlador global de trabajos.  Se utiliza
                      // la clase [Trabajo] importada del modelo.
                      // Parse the cost input; default to 0 if invalid.
                      final costoTexto = costoController.text.trim();
                      final double costoValue = costoTexto.isNotEmpty
                          ? double.tryParse(costoTexto) ?? 0.0
                          : 0.0;
                      final nuevo = Trabajo(
                        titulo: title,
                        cliente: client,
                        fechaInicio: startDate!,
                        fechaFin: endDate!,
                        estado: status,
                        descripcion: '',
                        ubicacion: locText.isEmpty
                            ? 'Ubicación no especificada'
                            : locText,
                        latitud: latValue,
                        longitud: lngValue,
                        costo: costoValue,
                        esCiclico: false,
                        frecuenciaCiclico: null,
                        proximaFecha: null,
                        empleadosAsignados: const [],
                      );
                      // Agregar a través del view model
                      context.read<TrabajosViewModel>().agregar(nuevo);
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Agregar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Muestra un diálogo para ver y reportar problemas desde el icono de
  /// notificaciones.  Los administradores ven todos los problemas
  /// pendientes con opciones para ignorar o resolver.  Técnicos y
  /// finanzas ven sólo sus problemas y pueden reportar uno nuevo.
  // Este método se dejó de utilizar después de centralizar la navegación a
  // `ProblemsPage`. Se mantiene para referencia y se ignora la
  // advertencia de elemento no utilizado.
  // ignore: unused_element
  void _openProblemsDialog() {
    final problemasVM = context.read<ProblemasViewModel>();
    if (widget.role == 'PERF_ADMIN') {
      // Administrador: mostrar lista de problemas con acciones
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) {
          return StatefulBuilder(
            builder: (context, setStateModal) {
              final problems = problemasVM.problemas;
              return AlertDialog(
                title: const Text('Problemas Reportados'),
                content: SizedBox(
                  width: double.maxFinite,
                  child: problems.isEmpty
                      ? const Text('No hay problemas pendientes.')
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: problems.length,
                          itemBuilder: (context, index) {
                            final p = problems[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(p.details),
                                  if (p.address != null && p.address!.isNotEmpty)
                                    Text('Dirección: ${p.address!}',
                                        style:
                                            const TextStyle(color: Colors.black54)),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      TextButton(
                                        onPressed: () {
                                          context.read<ProblemasViewModel>().ignorar(index);
                                          setStateModal(() {});
                                        },
                                        child: const Text('Ignorar'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () {
                                          context.read<ProblemasViewModel>().resolver(index);
                                          setStateModal(() {});
                                        },
                                        child: const Text('Resolver'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                ],
              );
            },
          );
        },
      );
    } else {
      // Técnico o finanzas: mostrar sus problemas y permitir reportar uno nuevo.
      final List<Problem> myProblems = problemasVM.problemas
          .where((p) => p.reporterName == widget.userName)
          .toList();
      // Obtener listas de trabajos y gastos para relacionar problemas.
      final trabajos = context.read<TrabajosViewModel>().trabajos;
      final gastos = context.read<GastosViewModel>().gastos;
      // Tipo de referencia definido según el rol.  Los técnicos
      // reportan problemas de trabajos; las finanzas, de gastos;
      // otros roles se consideran "Otro".
      final String defaultTipo;
      if (widget.role == 'PERF_TEC') {
        defaultTipo = 'Trabajo';
      } else if (widget.role == 'PERF_FIN') {
        defaultTipo = 'Gasto';
      } else {
        defaultTipo = 'Otro';
      }
      String selectedTipo = defaultTipo;
      String? selectedRefId;
      final rootContext = context; // ignore: unused_local_variable
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) {
          final titleController = TextEditingController();
          final detailsController = TextEditingController();
          final addressController = TextEditingController();
          final imageController = TextEditingController();
          return StatefulBuilder(
            builder: (context, setStateDialog) {
              // Construir lista de opciones de referencia según el tipo seleccionado
              List<DropdownMenuItem<String>> buildRefItems() {
                if (selectedTipo == 'Trabajo') {
                  return trabajos
                      .map((t) => DropdownMenuItem(
                            value: t.id,
                            child: Text(t.titulo),
                          ))
                      .toList();
                } else if (selectedTipo == 'Gasto') {
                  return gastos
                      .map((g) => DropdownMenuItem(
                            value: g.id,
                            child: Text('Gasto ${g.monto.toStringAsFixed(2)}'),
                          ))
                      .toList();
                } else {
                  return [];
                }
              }
              return AlertDialog(
                title: const Text('Mis Problemas'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (myProblems.isEmpty)
                        const Text('No hay problemas reportados.')
                      else
                        SizedBox(
                          height: 200,
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: myProblems.length,
                            itemBuilder: (context, index) {
                              final p = myProblems[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.title,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(p.details),
                                    if (p.address != null && p.address!.isNotEmpty)
                                      Text('Dirección: ${p.address!}',
                                          style: const TextStyle(color: Colors.black54)),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Reportar nuevo problema',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Mostrar el tipo de referencia predefinido.  Este
                      // valor no es editable por el usuario.
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Tipo de referencia: $selectedTipo',
                            style: Theme.of(context).textTheme.bodyMedium),
                      ),
                      const SizedBox(height: 8),
                      // Selección de la entidad según el tipo
                      if (selectedTipo != 'Otro')
                        DropdownButtonFormField<String>(
                          decoration: InputDecoration(
                            labelText: selectedTipo == 'Trabajo'
                                ? 'Seleccionar trabajo'
                                : 'Seleccionar gasto',
                            border: const OutlineInputBorder(),
                          ),
                          initialValue: selectedRefId,
                          items: buildRefItems(),
                          onChanged: (val) {
                            setStateDialog(() {
                              selectedRefId = val;
                            });
                          },
                        ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Título',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: detailsController,
                        decoration: const InputDecoration(
                          labelText: 'Detalles del problema',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: addressController,
                        decoration: const InputDecoration(
                          labelText: 'Dirección (opcional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: imageController,
                        decoration: const InputDecoration(
                          labelText: 'Ruta de imagen (opcional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      final title = titleController.text.trim();
                      final details = detailsController.text.trim();
                      final addr = addressController.text.trim();
                      final img = imageController.text.trim();
                      if (title.isNotEmpty && details.isNotEmpty) {
                        final nuevo = Problem(
                          titulo: title,
                          detalles: details,
                          nombreReportante: widget.userName,
                          rolReportante: widget.role,
                          direccion: addr.isEmpty ? null : addr,
                          rutaImagen: img.isEmpty ? null : img,
                          referenciaTipo: selectedTipo,
                          referenciaId: selectedTipo == 'Otro' ? null : selectedRefId,
                        );
                        problemasVM.agregar(nuevo);
                        // Actualizar la lista local y limpiar campos sin cerrar el diálogo
                        setStateDialog(() {
                          myProblems.add(nuevo);
                          titleController.clear();
                          detailsController.clear();
                          addressController.clear();
                          imageController.clear();
                          // Restablecer el tipo al predeterminado
                          selectedTipo = defaultTipo;
                          selectedRefId = null;
                        });
                        // No se muestra SnackBar en el diálogo.  El
                        // problema aparecerá en la lista inmediatamente.
                      }
                    },
                    child: const Text('Enviar'),
                  ),
                ],
              );
            },
          );
        },
      );
    }
  }
}


/// Accordion widget to display a job with expandable details.  When
/// collapsed it shows the title, client, date range and status.  When
/// expanded it reveals the job's location and an optional mini map.
class _JobAccordion extends StatelessWidget {
  const _JobAccordion({
    required this.trabajo,
    required this.role,
    this.onTap,
  });
  final Trabajo trabajo;
  final String role;
  final VoidCallback? onTap;

  Color _statusColor(BuildContext context) {
    // Select a color for the status chip based on the job status.
    final scheme = Theme.of(context).colorScheme;
    switch (trabajo.estado) {
      case 'Pendiente':
        return scheme.error; // use error for pending (red-ish)
      case 'En Progreso':
        return scheme.primary; // use primary (blue) for in progress
      case 'Completo':
        return Colors.green; // success color; may not be in scheme
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12))),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                trabajo.titulo,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                // Aplica una semitransparencia al color de estado sin
                // utilizar propiedades de color en desuso.  withAlpha
                // multiplica la opacidad por 255.
                color: statusColor.withAlpha((255 * 0.15).round()),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                trabajo.estado,
                style: TextStyle(color: statusColor, fontSize: 12),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cliente: ${trabajo.cliente}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Colors.black54)),
              const SizedBox(height: 2),
              Text('Fechas: ${trabajo.rangoFechas}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Colors.black54)),
            ],
          ),
        ),
        childrenPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Ubicación: ${trabajo.ubicacion ?? 'No especificada'}',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 8),
          if (trabajo.latitud != null && trabajo.longitud != null) ...[
            MiniMap(
              lat: trabajo.latitud!,
              lng: trabajo.longitud!,
              width: 900,
              height: 320,
            ),
            const SizedBox(height: 16),
          ],
          // Mostrar el costo si está definido y es mayor que cero.
          // Mostrar el costo solo si el usuario no es técnico.
          if (role != 'PERF_TEC' && trabajo.costo > 0) ...[
            Text(
              'Costo: \$${trabajo.costo.toStringAsFixed(2)}',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
          ],
          if (onTap != null)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Ver detalle'),
              ),
            ),
        ],
      ),
    );
  }
}