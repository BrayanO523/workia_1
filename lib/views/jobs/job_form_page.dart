import 'package:anubis_gpt_logo/models/cliente.dart';
import 'package:anubis_gpt_logo/models/trabajo_asignado.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:anubis_gpt_logo/models/usuario.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/empresa_viewmodel.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
// Se eliminan las importaciones de ViewModels y modelos de
// asignaciones.  La selección de clientes y técnicos ya no se
// realiza desde este formulario.  Las asignaciones se gestionan
// desde la vista de listados.

/// Form page for creating a new job or editing an existing one.
/// When [job] is null a new job is added; otherwise the existing
/// job is updated.  The form collects title, client, start and
/// end dates and status.
class JobFormPage extends StatefulWidget {
  const JobFormPage({super.key, this.job, required this.role});
  final Job? job;

  /// Rol del usuario que edita o crea el trabajo.  Esto se utiliza
  /// para determinar si puede ver o editar campos como el costo y
  /// para ajustar la interfaz.
  final String role;

  @override
  State<JobFormPage> createState() => _JobFormPageState();
}

class _JobFormPageState extends State<JobFormPage> {
  /// Clave para validar el formulario.
  final _formKey = GlobalKey<FormState>();

  /// Controlador del campo de título.
  late TextEditingController _titleController;

  /// Controlador del campo de costo.  Si el valor no es numérico
  /// se interpretará como 0.0.
  late TextEditingController _costController;

  /// Indica si el trabajo se repetirá periódicamente.  Cuando es
  /// verdadero se habilita la selección de frecuencia.
  bool _isCyclic = false;

  /// Frecuencia de repetición del trabajo cíclico (mensual, trimestral, anual).
  String _frequency = 'mensual';

  /// Descripción del trabajo.
  String _description = '';

  /// Conjuntos de identificadores de clientes y técnicos seleccionados
  /// para asignar este trabajo.  Estos sets se utilizan tanto al
  /// crear un trabajo nuevo como al editar uno existente.  En el
  /// modo de edición se inicializan con los identificadores de
  /// clientes y técnicos que ya tienen asignaciones activas para el
  /// trabajo.
  final Set<String> _selectedClientIds = <String>{};
  final Set<String> _selectedTechnicianIds = <String>{};

  /// Rango de fechas seleccionado para el trabajo (opcional).  Si
  /// ninguno de estos valores se establece, las asignaciones
  /// creadas desde este formulario utilizan la fecha actual como
  /// inicio y fin.
  DateTime? _selectedStartDate;
  DateTime? _selectedEndDate;

  /// Abre un diálogo de calendario para seleccionar un rango de fechas
  /// utilizando el paquete `calendar_date_picker2`.  El usuario
  /// puede seleccionar fechas de inicio y fin de forma compacta.  El
  /// rango resultante se guarda en [_selectedStartDate] y
  /// [_selectedEndDate].
  Future<void> _selectDateRange() async {
    // Preparar la lista de valores iniciales para el calendario.
    final List<DateTime?> initialValues = [];
    if (_selectedStartDate != null) {
      initialValues.add(_selectedStartDate);
    }
    if (_selectedEndDate != null) {
      initialValues.add(_selectedEndDate);
    }
    final results = await showCalendarDatePicker2Dialog(
      context: context,
      config: CalendarDatePicker2WithActionButtonsConfig(
        calendarType: CalendarDatePicker2Type.range,
      ),
      dialogSize: const Size(325, 400),
      value: initialValues,
    );
    if (results != null && results.length >= 2) {
      setState(() {
        _selectedStartDate = results[0];
        _selectedEndDate = results[1];
      });
    }
  }

  /// Permite al usuario seleccionar uno o más técnicos desde un diálogo.
  /// Se cargan los usuarios con perfil de técnico desde el view model
  /// [UsuariosViewModel].  Las selecciones se guardan en
  /// [_selectedTechnicianIds].  Durante la edición de un trabajo se
  /// inicializan previamente con las asignaciones vigentes.
  Future<void> _selectEmployees() async {
    final usuariosVM = context.read<UsuariosViewModel>();
    // Filtrar únicamente técnicos
    final tecnicos = usuariosVM.usuarios
        .where((u) => u.perfilId == 'PERF_TEC')
        .toList();
    // Copiar selección actual a una lista temporal
    var tempSelected = List<String>.from(_selectedTechnicianIds);
    String search = '';
    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            // Filtrar técnicos por búsqueda
            final filtered = tecnicos
                .where(
                  (u) => u.nombre.toLowerCase().contains(search.toLowerCase()),
                )
                .toList();
            return AlertDialog(
              title: const Text('Seleccionar técnicos'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Campo de búsqueda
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
                              value: tempSelected.contains(u.id),
                              title: Text(u.nombre),
                              onChanged: (checked) {
                                setStateDialog(() {
                                  if (checked == true) {
                                    if (!tempSelected.contains(u.id)) {
                                      tempSelected.add(u.id);
                                    }
                                  } else {
                                    tempSelected.remove(u.id);
                                  }
                                  tempSelected = List<String>.from(
                                    tempSelected,
                                  );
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
                      _selectedTechnicianIds
                        ..clear()
                        ..addAll(tempSelected);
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

  /// Permite al usuario seleccionar uno o más clientes desde un diálogo.
  /// Los clientes se cargan desde [ClientesViewModel].  Las
  /// selecciones se guardan en [_selectedClientIds].  Durante la
  /// edición se inicializan previamente con las asignaciones activas.
  Future<void> _selectClients() async {
    final clientesVM = context.read<ClientesViewModel>();
    final listaClientes = clientesVM.clientes;
    var tempSelected = List<String>.from(_selectedClientIds);
    String search = '';
    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final filtered = listaClientes
                .where(
                  (c) => c.nombre.toLowerCase().contains(search.toLowerCase()),
                )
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
                              value: tempSelected.contains(c.id),
                              title: Text(c.nombre),
                              onChanged: (checked) {
                                setStateDialog(() {
                                  if (checked == true) {
                                    if (!tempSelected.contains(c.id)) {
                                      tempSelected.add(c.id);
                                    }
                                  } else {
                                    tempSelected.remove(c.id);
                                  }
                                  tempSelected = List<String>.from(
                                    tempSelected,
                                  );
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
                      _selectedClientIds
                        ..clear()
                        ..addAll(tempSelected);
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

  /// Indica si ya se inicializaron las selecciones de clientes y
  /// técnicos a partir de las asignaciones existentes.  Se utiliza
  /// para evitar re‑inicializar en cada reconstrucción de la vista.
  bool _initSelections = false;

  @override
  void initState() {
    super.initState();
    final j = widget.job;
    _titleController = TextEditingController(text: j?.titulo ?? '');
    _costController = TextEditingController(
      text: j?.costo != null ? j!.costo.toString() : '',
    );

    // Inicializar campos de ciclo a partir del trabajo si se está editando.
    _isCyclic = j?.esCiclico ?? false;
    _frequency = j?.frecuenciaCiclico ?? 'mensual';

    // Inicializar la descripción del trabajo.
    _description = j?.descripcion ?? '';

    // Cargar usuarios, clientes y asignaciones después del primer frame.
    // También inicializar las selecciones de clientes y técnicos cuando
    // se edita un trabajo, una vez cargadas las asignaciones.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final clientesVM = context.read<ClientesViewModel>();
      final usuariosVM = context.read<UsuariosViewModel>();
      final asignadosVM = context.read<TrabajosAsignadosViewModel>();
      // Cargar listas si están vacías
      if (clientesVM.clientes.isEmpty) {
        await clientesVM.cargarClientes();
      }
      if (usuariosVM.usuarios.isEmpty) {
        await usuariosVM.cargarUsuarios();
      }
      // Cargar asignaciones siempre para tener la información actual
      await asignadosVM.cargarTrabajosAsignados();

      // Si estamos editando un trabajo, inicializar las selecciones de
      // clientes y técnicos a partir de las asignaciones activas.
      if (widget.job != null && !_initSelections) {
        // Buscar asignaciones activas del trabajo.  Puede que el id
        // del trabajo en el modelo sea el id del documento de la
        // asignación (en listas como mis trabajos) en lugar del id
        // del catálogo, por lo que se compara tanto por trabajoId
        // como por el título del trabajo.
        final asignaciones = asignadosVM.trabajos.where((a) {
          final matchesId =
              a.trabajoId == widget.job!.id || a.id == widget.job!.id;
          final matchesTitle = a.tituloTrabajo == widget.job!.titulo;
          return a.activo && (matchesId || matchesTitle);
        }).toList();
        final newClientIds = <String>{};
        final newTechIds = <String>{};
        for (final a in asignaciones) {
          newClientIds.add(a.clienteId);
          newTechIds.addAll(a.tecnicosAsignados);
        }
        if (mounted) {
          setState(() {
            _selectedClientIds
              ..clear()
              ..addAll(newClientIds);
            _selectedTechnicianIds
              ..clear()
              ..addAll(newTechIds);
            _initSelections = true;
          });
        } else {
          _selectedClientIds
            ..clear()
            ..addAll(newClientIds);
          _selectedTechnicianIds
            ..clear()
            ..addAll(newTechIds);
          _initSelections = true;
        }
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _costController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Mantener por compatibilidad: si por algún motivo las
    // asignaciones se cargan después de initState y aún no se
    // inicializaron las selecciones, inicializarlas aquí.  Esto
    // garantiza que la vista se actualice cuando las asignaciones
    // estén disponibles.
    if (!_initSelections && widget.job != null) {
      final asignadosVM = context.read<TrabajosAsignadosViewModel>();
      final asignaciones = asignadosVM.trabajos.where((a) {
        final matchesId =
            a.trabajoId == widget.job!.id || a.id == widget.job!.id;
        final matchesTitle = a.tituloTrabajo == widget.job!.titulo;
        return a.activo && (matchesId || matchesTitle);
      }).toList();
      if (asignaciones.isNotEmpty) {
        final newClientIds = <String>{};
        final newTechIds = <String>{};
        for (final a in asignaciones) {
          newClientIds.add(a.clienteId);
          newTechIds.addAll(a.tecnicosAsignados);
        }
        _selectedClientIds
          ..clear()
          ..addAll(newClientIds);
        _selectedTechnicianIds
          ..clear()
          ..addAll(newTechIds);
        _initSelections = true;
      }
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // Ya no se requieren fechas de inicio y fin para crear un trabajo.
    // Parse cost from the cost controller.  If parsing fails set to zero.
    double costo = 0.0;
    final costStr = _costController.text.trim();
    if (costStr.isNotEmpty) {
      final costParsed = double.tryParse(costStr);
      if (costParsed != null) {
        costo = costParsed;
      }
    }
    // Calcular la próxima fecha en trabajos cíclicos según la frecuencia
    // aunque no se persiste en la colección de trabajos.  Se utiliza
    // un cálculo simple basado en la fecha actual.
    DateTime? nextDate;
    if (_isCyclic) {
      final baseDate = DateTime.now();
      switch (_frequency) {
        case 'mensual':
          nextDate = DateTime(baseDate.year, baseDate.month + 1, baseDate.day);
          break;
        case 'trimestral':
          nextDate = DateTime(baseDate.year, baseDate.month + 3, baseDate.day);
          break;
        case 'anual':
          nextDate = DateTime(baseDate.year + 1, baseDate.month, baseDate.day);
          break;
        default:
          nextDate = DateTime(baseDate.year, baseDate.month + 1, baseDate.day);
      }
    }
    // Normalizar las fechas seleccionadas (si existen) a las 12:00
    // para cumplir con los campos obligatorios del modelo.  Si no hay
    // rango seleccionado se utiliza la fecha actual.  Estas fechas
    // se guardan sólo en memoria ya que el catálogo de trabajos no
    // persiste fechas de ejecución.
    final DateTime now = DateTime.now();
    final normalizedStart = DateTime(
      _selectedStartDate?.year ?? now.year,
      _selectedStartDate?.month ?? now.month,
      _selectedStartDate?.day ?? now.day,
      12,
    );
    final normalizedEnd = DateTime(
      _selectedEndDate?.year ?? now.year,
      _selectedEndDate?.month ?? now.month,
      _selectedEndDate?.day ?? now.day,
      12,
    );
    // Generar el identificador del trabajo.  Si se está editando un
    // trabajo existente se conserva su id.  De lo contrario se usa
    // una convención similar a la del repositorio Firestore: se
    // antepone "TRB_" al título normalizado (sin espacios y en
    // mayúsculas) para evitar colisiones.  Esto nos permite
    // construir asignaciones que referencian el trabajo antes de
    // persistirlo.
    final jobId = widget.job?.id.isNotEmpty == true
        ? widget.job!.id
        : 'TRB_' +
              _titleController.text
                  .trim()
                  .replaceAll(RegExp(r'\s+'), '_')
                  .toUpperCase();
    // Crear o actualizar el trabajo en la colección de trabajos.
    // No almacenamos técnicos ni clientes asignados en el catálogo,
    // ya que esa información pertenece a la colección
    // trabajosAsignados.
    // Obtener el id de la empresa asociada al usuario actual.  Si
    // estamos creando un nuevo trabajo y el id del trabajo no
    // existe, utilizamos el id de la empresa obtenida desde
    // EmpresaViewModel.  Esto asegura que todos los trabajos
    // pertenecen a la empresa del usuario creador.
    final empresaVM = context.read<EmpresaViewModel?>();
    final empresaIdActual = empresaVM?.empresa?.id ?? '';
    final nuevoTrabajo = Trabajo(
      id: jobId,
      titulo: _titleController.text.trim(),
      // Cliente y clienteId ya no se asignan al catálogo de trabajos.
      cliente: '',
      clienteId: '',
      // Utilizar la fecha actual como fechaInicio y fechaFin para
      // satisfacer los campos obligatorios del modelo.  Estas fechas
      // no se persistirán en Firestore.
      fechaInicio: normalizedStart,
      fechaFin: normalizedEnd,
      // El estado del trabajo se omite en la base de datos; se deja
      // vacío aquí.
      estado: '',
      descripcion: _description.trim(),
      costo: costo,
      // Limpiar listas de asignados para que no se guarden en trabajos.
      empleadosAsignados: const [],
      clientesAsignados: const [],
      esCiclico: _isCyclic,
      frecuenciaCiclico: _isCyclic ? _frequency : null,
      proximaFecha: _isCyclic ? nextDate : null,
      // Empresa y auditoría se manejan en el repositorio.
      empresaId: widget.job?.empresaId.isNotEmpty == true
          ? widget.job!.empresaId
          : empresaIdActual,
      fechaCreacion: widget.job?.fechaCreacion ?? DateTime.now(),
      fechaActualizacion: DateTime.now(),
      creadoPor: widget.job?.creadoPor ?? '',
      actualizadoPor: widget.job?.actualizadoPor ?? '',
    );
    final trabajosVM = context.read<TrabajosViewModel>();
    // Guardar el trabajo en el catálogo
    if (widget.job == null) {
      await trabajosVM.agregar(nuevoTrabajo);
    } else {
      await trabajosVM.actualizar(nuevoTrabajo);
    }
    // Gestionar asignaciones: permitir asignar clientes y técnicos
    // seleccionados desde este formulario.  Las asignaciones se
    // almacenan en la colección `trabajosAsignados` y no se
    // guardan en el catálogo de trabajos.  También se manejan
    // desasignaciones de clientes y actualizaciones de técnicos.
    final asignadosVM = context.read<TrabajosAsignadosViewModel>();
    // Calcular la próxima fecha para asignaciones cíclicas.
    DateTime? proxima;
    if (nuevoTrabajo.esCiclico) {
      final now = DateTime.now();
      switch (nuevoTrabajo.frecuenciaCiclico) {
        case 'mensual':
          proxima = DateTime(now.year, now.month + 1, now.day);
          break;
        case 'trimestral':
          proxima = DateTime(now.year, now.month + 3, now.day);
          break;
        case 'anual':
          proxima = DateTime(now.year + 1, now.month, now.day);
          break;
        default:
          proxima = DateTime(now.year, now.month + 1, now.day);
      }
    }
    // Obtener asignaciones activas existentes para este trabajo.
    final List<TrabajoAsignado> oldAssignments = asignadosVM.trabajos
        .where((a) => a.trabajoId == nuevoTrabajo.id && a.activo)
        .toList();
    // 1. Desactivar asignaciones cuyos clientes ya no están seleccionados.
    for (final asig in oldAssignments) {
      if (!_selectedClientIds.contains(asig.clienteId)) {
        await asignadosVM.cancelar(asig.id);
      } else {
        // 2. Actualizar los técnicos asignados para asignaciones que se mantienen.
        final newTechList = _selectedTechnicianIds.toList();
        // Solo actualizar si difiere la lista de técnicos o si otros campos cambiaron.
        if (!listEquals(asig.tecnicosAsignados, newTechList) ||
            asig.precioBase != nuevoTrabajo.costo ||
            asig.precioFinal != nuevoTrabajo.costo ||
            asig.esCiclico != nuevoTrabajo.esCiclico ||
            asig.frecuenciaCiclico != nuevoTrabajo.frecuenciaCiclico) {
          final actualizado = asig.copyWith(
            tecnicosAsignados: newTechList,
            precioBase: nuevoTrabajo.costo,
            precioFinal: nuevoTrabajo.costo,
            esCiclico: nuevoTrabajo.esCiclico,
            frecuenciaCiclico: nuevoTrabajo.frecuenciaCiclico,
            proximaFecha: proxima,
            fechaActualizacion: DateTime.now(),
            activo: true,
          );
          await asignadosVM.actualizar(actualizado);
        }
      }
    }
    // 3. Crear nuevas asignaciones para clientes seleccionados que no tenían una asignación activa.
    for (final clientId in _selectedClientIds) {
      final existeActiva = oldAssignments.any(
        (a) => a.clienteId == clientId && a.activo,
      );
      if (!existeActiva) {
        final nuevaAsignacion = TrabajoAsignado(
          id: '',
          trabajoId: nuevoTrabajo.id,
          tituloTrabajo: nuevoTrabajo.titulo,
          precioBase: nuevoTrabajo.costo,
          precioFinal: nuevoTrabajo.costo,
          clienteId: clientId,
          estado: 'Pendiente',
          // Si el usuario seleccionó un rango de fechas, usar esos valores;
          // de lo contrario utilizar la fecha actual.  Se normaliza a las 12:00
          // para coincidir con la convención utilizada en otras partes del código.
          fechaInicio: _selectedStartDate != null
              ? DateTime(
                  _selectedStartDate!.year,
                  _selectedStartDate!.month,
                  _selectedStartDate!.day,
                  12,
                )
              : DateTime.now(),
          fechaFin: _selectedEndDate != null
              ? DateTime(
                  _selectedEndDate!.year,
                  _selectedEndDate!.month,
                  _selectedEndDate!.day,
                  12,
                )
              : DateTime.now(),
          proximaFecha: proxima,
          esCiclico: nuevoTrabajo.esCiclico,
          frecuenciaCiclico: nuevoTrabajo.frecuenciaCiclico,
          tecnicosAsignados: _selectedTechnicianIds.toList(),
          empresaId: nuevoTrabajo.empresaId,
          activo: true,
          fechaCreacion: DateTime.now(),
          fechaActualizacion: DateTime.now(),
          creadoPor: widget.job?.creadoPor ?? '',
          actualizadoPor: widget.job?.actualizadoPor ?? '',
        );
        await asignadosVM.agregar(nuevaAsignacion);
      }
    }
    // Volver a la vista anterior
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  // Las funciones de selección de empleados y clientes se definen
  // arriba para permitir elegir técnicos y clientes desde un diálogo.
  // Las fechas de ejecución ya no se editan desde este formulario; se
  // gestionan en el flujo de asignaciones.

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Sección de información general
                Container(
                  padding: const EdgeInsets.all(0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Información del trabajo',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Título',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Requerido'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: _description,
                        decoration: const InputDecoration(
                          labelText: 'Descripción',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 3,
                        onChanged: (val) {
                          _description = val;
                        },
                      ),
                      const SizedBox(height: 12),
                      if (widget.role != 'PERF_TEC') ...[
                        TextFormField(
                          controller: _costController,
                          decoration: const InputDecoration(
                            labelText: 'Costo (ingreso) del trabajo',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Opciones adicionales de ciclo, rango de fechas y asignaciones.
                ExpansionTile(
                  title: const Text('Opciones adicionales'),
                  childrenPadding: EdgeInsets.zero,
                  initiallyExpanded: false,
                  children: [
                    // Sección de configuración cíclica
                    Container(
                      padding: const EdgeInsets.all(0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Repetición',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          SwitchListTile(
                            title: const Text('Trabajo cíclico'),
                            value: _isCyclic,
                            onChanged: (val) {
                              setState(() {
                                _isCyclic = val;
                              });
                            },
                          ),
                          if (_isCyclic) ...[
                            DropdownButtonFormField<String>(
                              value: _frequency,
                              decoration: const InputDecoration(
                                labelText: 'Frecuencia',
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'mensual',
                                  child: Text('Mensual'),
                                ),
                                DropdownMenuItem(
                                  value: 'trimestral',
                                  child: Text('Trimestral'),
                                ),
                                DropdownMenuItem(
                                  value: 'anual',
                                  child: Text('Anual'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _frequency = val;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Selector de rango de fechas opcional
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Rango de fechas'),
                      subtitle: Text(
                        (_selectedStartDate != null && _selectedEndDate != null)
                            ? '${_selectedStartDate!.day}/${_selectedStartDate!.month}/${_selectedStartDate!.year} - '
                                  '${_selectedEndDate!.day}/${_selectedEndDate!.month}/${_selectedEndDate!.year}'
                            : 'Opcional',
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: _selectDateRange,
                    ),
                    const SizedBox(height: 12),
                    // Selección de clientes
                    Consumer<ClientesViewModel>(
                      builder: (context, cliVM, _) {
                        final allClients = cliVM.clientes;
                        final selectedList = allClients
                            .where((c) => _selectedClientIds.contains(c.id))
                            .toList();
                        return Column(
                          children: [
                            DropdownSearch<Cliente>.multiSelection(
                              items: (String? filter, LoadProps? loadProps) =>
                                  allClients,
                              itemAsString: (Cliente c) => c.nombre,
                              selectedItems: selectedList,
                              popupProps: const PopupPropsMultiSelection.menu(
                                showSearchBox: true,
                              ),
                              onChanged: (List<Cliente> selected) {
                                setState(() {
                                  _selectedClientIds
                                    ..clear()
                                    ..addAll(selected.map((c) => c.id));
                                });
                              },
                              compareFn: (Cliente? a, Cliente? b) =>
                                  (a == null || b == null)
                                  ? false
                                  : a.id == b.id,
                              decoratorProps: const DropDownDecoratorProps(
                                decoration: InputDecoration(
                                  labelText: 'Clientes asignados',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        );
                      },
                    ),
                    // Selección de técnicos
                    Consumer<UsuariosViewModel>(
                      builder: (context, usuariosVM, _) {
                        final tecnicos = usuariosVM.usuarios
                            .where((u) => u.perfilId == 'PERF_TEC')
                            .toList();
                        final selectedList = tecnicos
                            .where((u) => _selectedTechnicianIds.contains(u.id))
                            .toList();
                        return Column(
                          children: [
                            DropdownSearch<Usuario>.multiSelection(
                              items: (String? filter, LoadProps? loadProps) =>
                                  tecnicos,
                              itemAsString: (Usuario u) => u.nombre,
                              selectedItems: selectedList,
                              popupProps: const PopupPropsMultiSelection.menu(
                                showSearchBox: true,
                              ),
                              onChanged: (List<Usuario> selected) {
                                setState(() {
                                  _selectedTechnicianIds
                                    ..clear()
                                    ..addAll(selected.map((u) => u.id));
                                });
                              },
                              compareFn: (Usuario? a, Usuario? b) =>
                                  (a == null || b == null)
                                  ? false
                                  : a.id == b.id,
                              decoratorProps: const DropDownDecoratorProps(
                                decoration: InputDecoration(
                                  labelText: 'Técnicos asignados',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        );
                      },
                    ),
                  ],
                ),
                // Botón Guardar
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
    );
  }
}
