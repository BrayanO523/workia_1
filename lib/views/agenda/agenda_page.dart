import 'package:flutter/material.dart';

import 'package:workia/views/settings/user_settings_page.dart';
import 'package:workia/models/material_expense.dart';
import 'package:workia/models/expenses_repository.dart';
// La clase Problem se utiliza únicamente en el repositorio de problemas y en la
// página de problemas.  Ya no se crean problemas directamente en esta página,
// por lo que se elimina la importación de Problem.
// import 'package:workia/models/problems_repository.dart';
import 'package:provider/provider.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:workia/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:workia/presentation/viewmodels/trabajos_viewmodel.dart';
// Importar ViewModel de trabajos asignados para obtener el estado desde la colección
import 'package:workia/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:workia/presentation/viewmodels/actividades_viewmodel.dart';
import 'package:workia/presentation/viewmodels/gastos_viewmodel.dart';
import 'package:workia/views/jobs/job_detail_page.dart';
// Importar modelo de trabajo para usar su tipo en el calendario
import 'package:workia/models/job.dart';
import 'package:workia/models/trabajo_asignado.dart';
import 'package:workia/models/usuario.dart';
import 'package:workia/views/problems/problems_page.dart';
// Importar diálogo reutilizable para reportar problemas
import 'package:workia/widgets/dialogo_reporte_problema.dart';
import 'package:workia/widgets/chatbot_sheet.dart';
// Para obtener nombres de clientes desde las asignaciones
import 'package:workia/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:workia/models/cliente.dart';
import 'package:workia/l10n/app_localizations.dart';
import 'package:workia/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:intl/intl.dart';

/// Página de agenda que combina un resumen del tablero con un
/// calendario, los trabajos del día, acciones rápidas y un
/// formulario para registrar actividades.  Las actividades
/// guardadas mediante el formulario se muestran en una lista.
/// Esta página mantiene estado para conservar los datos del
/// formulario y la lista de actividades.
class AgendaPage extends StatefulWidget {
  const AgendaPage({
    super.key,
    required this.userName,
    required this.role,
    required this.userId,
    required this.empresaId,
  });
  final String userName;
  final String role;

  /// Identificador del usuario que ha iniciado sesión.
  final String userId;

  /// Identificador de la empresa asociada al usuario.
  final String empresaId;

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  // Estado del calendario.  [_currentMonth] determina el mes actualmente
  // visible en el calendario.  [_selectedDate] guarda la fecha que el
  // usuario ha seleccionado para ver sus trabajos.  Cuando es nula,
  // no se muestra ninguna lista de trabajos para una fecha concreta.
  DateTime _currentMonth = DateTime.now();
  DateTime? _selectedDate;

  // Mapa que asigna a cada trabajo un color único para
  // representarlo en el calendario.  De esta forma las fechas
  // con trabajos se colorean con diferentes tonos.  El color se
  // asigna la primera vez que se encuentra el trabajo.
  final Map<String, Color> _jobColors = {};

  // === Filtros y búsqueda para los trabajos de un día ===
  // Se han eliminado los campos de búsqueda y estado a nivel de agenda.
  // El filtrado de trabajos se gestiona desde los modales donde se
  // muestran las listas de trabajos, por lo que no es necesario mantener
  // estos estados en el propio widget de la agenda.

  /// Devuelve un color asociado al identificador del trabajo.  Si
  /// aún no se ha asignado, se elige el siguiente color de una
  /// lista predefinida de tonos y se guarda en [_jobColors].
  Color _colorForJob(String jobId) {
    final palette = [
      Theme.of(context).primaryColor,
      Colors.green,
      Theme.of(context).primaryColor.withValues(alpha: 0.8),
      Colors.orange,
      Colors.teal,
      Colors.red,
      Theme.of(context).primaryColor.withValues(alpha: 0.6),
      Colors.pink,
    ];
    if (_jobColors.containsKey(jobId)) {
      return _jobColors[jobId]!;
    }
    final color = palette[_jobColors.length % palette.length];
    _jobColors[jobId] = color;
    return color;
  }

  // Se eliminaron las variables asociadas al formulario de
  // registro de actividades (_selectedJob, _selectedStatus,
  // _startTime, _endTime, _breakController, _notesController y
  // _activities) porque este formulario ya no se utiliza.  Esto
  // simplifica el estado de la agenda.

  /// Lista de trabajos correspondientes a la fecha actualmente
  /// Lista de trabajos para la fecha seleccionada.  Aunque se mantiene
  /// aquí para fines internos (por ejemplo, métricas), ya no se muestra
  /// debajo del calendario.  Al seleccionar una fecha se muestra un
  /// modal con los trabajos correspondientes.

  /// Convierte una lista de [TrabajoAsignado] en una lista de [Trabajo]
  /// utilizando la información del catálogo de trabajos para completar
  /// campos como título, descripción, cliente y costo.  El estado,
  /// fechas y técnicos se obtienen de la asignación.  Esta función
  /// facilita reutilizar componentes existentes que consumen instancias
  /// de [Trabajo] en lugar de [TrabajoAsignado].
  List<Trabajo> _mapAsignacionesToTrabajos(
    List<TrabajoAsignado> asignaciones,
    List<Trabajo> catalogo,
  ) {
    // Obtener nombres de clientes desde el view model para cada asignación.
    final clientesVM = context.read<ClientesViewModel>();
    final clientesList = clientesVM.clientes;
    final usuariosVM = context.read<UsuariosViewModel>();
    final usuariosList = usuariosVM.usuarios;
    return asignaciones.map((a) {
      // Buscar el trabajo de catálogo asociado o crear uno mínimo.
      final Trabajo base = catalogo.firstWhere(
        (t) => t.id == a.trabajoId,
        orElse: () => Trabajo(
          id: a.trabajoId,
          titulo: a.tituloTrabajo.isNotEmpty ? a.tituloTrabajo : a.trabajoId,
          cliente: '',
          clienteId: a.clienteId.isNotEmpty ? a.clienteId : '',
          fechaInicio: a.fechaInicio,
          fechaFin: a.fechaFin,
          estado: a.estado.replaceAll('_', ' '),
          descripcion: '',
          costo: 0.0,
          esCiclico: a.esCiclico,
          frecuenciaCiclico: a.frecuenciaCiclico,
          proximaFecha: a.proximaFecha,
          empleadosAsignados: a.tecnicosAsignados,
          clientesAsignados: const [],
          empresaId: a.empresaId,
        ),
      );
      // Obtener el nombre del cliente asociado a la asignación
      String clientName = '';
      if (a.clienteId.isNotEmpty) {
        final match = clientesList.firstWhere(
          (c) => c.id == a.clienteId,
          orElse: () => Cliente(
            id: a.clienteId,
            nombre: a.clienteId,
            razonSocial: '',
            personaContacto: '',
            telefono: '',
            correo: '',
            direccion: '',
          ),
        );
        clientName = match.nombre;
      }
      final clientesAsignados = <String>[];
      if (clientName.isNotEmpty) {
        clientesAsignados.add(clientName);
      } else if (base.cliente.isNotEmpty) {
        clientesAsignados.add(base.cliente);
      }

      // Convertir las IDs de técnicos a nombres para mostrar en
      // filtros y tarjetas.  Si no se encuentra el usuario, se
      // conserva el ID.
      final List<String> techNames = a.tecnicosAsignados.map((techId) {
        final user = usuariosList.firstWhere(
          (u) => u.id == techId,
          orElse: () => Usuario(
            id: '',
            authUid: '',
            nombre: techId,
            email: '',
            idEmpresa: '',
            perfilId: '',
          ),
        );
        return user.nombre;
      }).toList();
      // Construir un trabajo utilizando la información disponible.  Se
      // toma como base el trabajo de catálogo, pero se sobreescriben
      // campos específicos de la asignación (fechas, estado, técnicos).
      return Trabajo(
        id: a.id.isNotEmpty ? a.id : a.trabajoId,
        titulo: a.tituloTrabajo.isNotEmpty ? a.tituloTrabajo : base.titulo,
        cliente: clientName.isNotEmpty ? clientName : base.cliente,
        clienteId: a.clienteId.isNotEmpty ? a.clienteId : base.clienteId,
        fechaInicio: a.fechaInicio,
        fechaFin: a.fechaFin,
        estado: a.estado.replaceAll('_', ' '),
        descripcion: base.descripcion,
        costo: a.precioFinal,
        esCiclico: a.esCiclico,
        frecuenciaCiclico: a.frecuenciaCiclico,
        proximaFecha: a.proximaFecha,
        empleadosAsignados: techNames,
        clientesAsignados: clientesAsignados,
        empresaId: base.empresaId.isNotEmpty ? base.empresaId : a.empresaId,
        fechaCreacion: base.fechaCreacion,
        fechaActualizacion: base.fechaActualizacion,
        creadoPor: base.creadoPor,
        actualizadoPor: base.actualizadoPor,
        latitud: base.latitud,
        longitud: base.longitud,
      );
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    // Cargar problemas pendientes al iniciar la página.  Se usa un
    // callback post‑frame para acceder al contexto de Provider.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProblemasViewModel>().cargarProblemas(widget.empresaId);
      // Cargar trabajos asignados para mostrar el estado correcto en la agenda.
      context.read<TrabajosAsignadosViewModel>().cargarTrabajosAsignados(
        widget.empresaId,
      );
      // Cargar todas las actividades para calcular métricas
      context.read<ActividadesViewModel>().cargarTodasActividades(
        widget.empresaId,
      );
      // Cargar catálogo de trabajos para obtener información de título, cliente y costos.
      context.read<TrabajosViewModel>().cargarTrabajos(widget.empresaId);
      // Cargar clientes para disponer de nombres en filtros y tarjetas.
      context.read<ClientesViewModel>().cargarClientes(widget.empresaId);
      // Cargar usuarios para disponer de nombres de técnicos en filtros.
      context.read<UsuariosViewModel>().cargarUsuarios(widget.empresaId);
    });
  }

  // Método eliminado: se deja la funcionalidad de reporte de problemas a
  // ProblemsPage y DialogoReporteProblema.  Este cuerpo se ha
  // eliminado completamente para evitar duplicación.

  // Método eliminado: ver nota anterior.  La funcionalidad de reportar
  // problemas se delega al widget reutilizable y a ProblemsPage.

  // Método eliminado: la lista completa de problemas se consulta en
  // ProblemsPage.  El administrador puede acceder a dicha página a
  // través del icono de notificaciones o las acciones rápidas.
  // ======================================================================
  // Descripción de cambios:
  //  - Se introduce un modal de detalle de trabajos por fecha que se
  //    muestra cuando el usuario toca un día en el calendario que
  //    contiene al menos un trabajo.  Este modal reutiliza el estilo
  //    empleado por las tarjetas de métricas, pero añade filtros
  //    agrupados en forma de acordeón para cliente, técnico y estado.
  //  - La lista de trabajos previamente incrustada en la vista
  //    (_buildTasksForSelectedDate) se reemplaza por este modal,
  //    de modo que la agenda sólo resalta la fecha seleccionada y
  //    delega la visualización de los trabajos al modal.
  //  - Se añaden filtros similares a los del modal de trabajos por
  //    fecha en las otras métricas.  Dependiendo de la métrica, se
  //    muestran filtros pertinentes (por ejemplo, por técnico en la
  //    métrica de horas registradas).  Los filtros se presentan como
  //    ExpansionTile (acordeones) para ahorrar espacio y ordenar la
  //    interfaz.

  /// Shows a dialog allowing a technician to register a material expense.
  /// The user can select a type of expense and enter a description.
  /// On confirmation, the expense is added to the pending list in the
  /// [ExpensesRepository].
  void _showRegisterMaterialExpenseDialog() {
    final t = AppLocalizations.of(context)!;
    String selectedType = t.materialsExpenseLabel;
    final descriptionController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              title: Text(
                AppLocalizations.of(context)!.registerMaterialExpenseTitle,
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Dropdown for expense type.  In a real app this
                    // list should come from Firestore (tipos de gastos).
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(
                          context,
                        )!.expenseTypeLabel,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: t.materialsExpenseLabel,
                          child: Text(t.materialsExpenseLabel),
                        ),
                        DropdownMenuItem(
                          value: t.fuelExpenseLabel,
                          child: Text(t.fuelExpenseLabel),
                        ),
                        DropdownMenuItem(
                          value: t.salariesExpenseLabel,
                          child: Text(t.salariesExpenseLabel),
                        ),
                        DropdownMenuItem(
                          value: t.officeExpenseLabel,
                          child: Text(t.officeExpenseLabel),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setStateModal(() => selectedType = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(
                          context,
                        )!.expenseDescriptionLabel,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.cancelButton),
                ),
                ElevatedButton(
                  onPressed: () {
                    final desc = descriptionController.text.trim();
                    if (desc.isNotEmpty) {
                      // Create a pending expense without amount.
                      ExpensesRepository.addPending(
                        MaterialExpense(type: selectedType, description: desc),
                      );
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            AppLocalizations.of(
                              context,
                            )!.expenseRegisteredMessage,
                          ),
                        ),
                      );
                    }
                  },
                  child: Text(AppLocalizations.of(context)!.registerButton),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Determina la etiqueta apropiada para el botón de acción de una
  /// tarjeta de trabajo según el rol del usuario y el estado del
  /// trabajo.  Los roles de administrador y finanzas siempre ven
  /// "Ver Detalles" porque no realizan tareas operativas.  Los
  /// técnicos ven acciones específicas según el contexto: registrar
  /// una actividad para trabajos activos o iniciar un trabajo
  /// pendiente.  Cualquier otro estado muestra "Ver Detalles".

  @override
  void dispose() {
    // No hay controladores que desechar porque hemos eliminado
    // los formularios de registro de actividades de esta vista.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        // backgroundColor: removed to use global theme
        body: RefreshIndicator(
          onRefresh: () async {
            final empresaId = widget.empresaId;
            await Future.wait([
              context.read<ProblemasViewModel>().cargarProblemas(empresaId),
              context
                  .read<TrabajosAsignadosViewModel>()
                  .cargarTrabajosAsignados(empresaId),
              context.read<ActividadesViewModel>().cargarTodasActividades(
                empresaId,
              ),
              context.read<TrabajosViewModel>().cargarTrabajos(empresaId),
              context.read<ClientesViewModel>().cargarClientes(empresaId),
              context.read<UsuariosViewModel>().cargarUsuarios(empresaId),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopBar(context),
                const SizedBox(height: 16),
                Text(
                  AppLocalizations.of(context)!.agendaTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppLocalizations.of(context)!.agendaSubtitle,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.grey[700]),
                ),
                const SizedBox(height: 16),
                _buildMetricsGrid(),
                const SizedBox(height: 16),
                // Calendario dinámico que permite navegar entre meses y
                // seleccionar una fecha para ver los trabajos asignados.
                _buildCalendarSection(context),
                const SizedBox(height: 16),
                // Lista de trabajos para la fecha seleccionada.  Si no se
                // ha seleccionado una fecha, no se muestra ninguna lista.
                // Eliminado: ya no mostramos la lista de trabajos debajo
                // del calendario.  Al tocar una fecha se abre un modal
                // directamente, de manera similar a las tarjetas de métricas.
                // El botón de problemas se ha movido al icono de
                // notificaciones en la barra superior.
              ],
            ),
          ),
        ),

        floatingActionButton: FloatingActionButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              builder: (_) => ChatbotSheet(
                userId: widget.userId,
                empresaId: widget.empresaId,
                role: widget.role,
              ),
            );
          },
          child: const Icon(Icons.chat_bubble_outline),
        ),
      ),
    );
  }

  /// Top bar with avatar, name, role and icons.
  Widget _buildTopBar(BuildContext context) {
    // Compute the initials from the user's name.
    String initials() {
      final parts = widget.userName.trim().split(RegExp(r'\s+'));
      if (parts.isEmpty) return '';
      if (parts.length == 1) {
        return parts.first.substring(0, 1).toUpperCase();
      }
      return (parts.first[0] + parts.last[0]).toUpperCase();
    }

    // Derive a label for the role.
    String roleLabel() {
      switch (widget.role) {
        case 'PERF_ADMIN':
          return AppLocalizations.of(context)!.roleAdmin;
        case 'PERF_FIN':
          return AppLocalizations.of(context)!.roleFinance;
        case 'PERF_TEC':
          return AppLocalizations.of(context)!.roleTech;
        default:
          return widget.role;
      }
    }

    return Row(
      children: [
        GestureDetector(
          onTap: () {
            // Open the user settings page when tapping the avatar.
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => UserSettingsPage(
                  userName: widget.userName,
                  role: widget.role,
                ),
              ),
            );
          },
          child: CircleAvatar(
            radius: 24,
            backgroundColor: Theme.of(context).primaryColor,
            child: Text(
              initials(),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.userName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              roleLabel(),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        const Spacer(),
        // Icono de notificaciones que muestra el listado de problemas.
        // Icono de notificaciones que muestra el listado de problemas.
        Builder(
          builder: (context) {
            final problemasVM = context.watch<ProblemasViewModel>();
            final asignadosVM = context.watch<TrabajosAsignadosViewModel>();

            var pendingProblems = problemasVM.problemas
                .where((p) => !p.resuelto && !p.ignorado)
                .toList();

            if (widget.role == 'PERF_TEC') {
              final myAssignments = asignadosVM.trabajos
                  .where((t) => t.tecnicosAsignados.contains(widget.userId))
                  .toList();

              pendingProblems = pendingProblems.where((p) {
                // 1. Reportado por mi
                if (p.reportadoPorId == widget.userId) return true;

                // 2. Relacionado con trabajo asignado a mi
                if (p.referenciaTipo == 'Trabajo' && p.referenciaId != null) {
                  final isMyAssignment = myAssignments.any(
                    (a) =>
                        a.id == p.referenciaId || a.trabajoId == p.referenciaId,
                  );
                  if (isMyAssignment) return true;
                }
                return false;
              }).toList();
            }

            final pendingCount = pendingProblems.length;

            return IconButton(
              icon: Badge(
                isLabelVisible: pendingCount > 0,
                label: Text('$pendingCount'),
                backgroundColor: Colors.red,
                child: const Icon(Icons.notifications),
              ),
              tooltip: AppLocalizations.of(context)!.problemsTooltip,
              onPressed: () {
                // Navegar a la página de problemas.
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProblemsPage(
                      userName: widget.userName,
                      role: widget.role,
                    ),
                  ),
                );
              },
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.settings),
          onPressed: () {
            // Navigate to user settings when tapping the settings icon.
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => UserSettingsPage(
                  userName: widget.userName,
                  role: widget.role,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // Nota: En esta versión el historial y el reporte de problemas están
  // disponibles desde el icono de notificaciones en la barra superior.
  // Se ha eliminado el botón y el método específicos que estaban aquí
  // (_buildProblemHistoryButton y _showMyProblemsDialog) para evitar
  // duplicar funcionalidad.

  String _normalizeStatus(String status) {
    return status.replaceAll('_', ' ').toLowerCase().trim();
  }

  String _localizedStatusLabel(String status, AppLocalizations t) {
    final normalized = _normalizeStatus(status);
    switch (normalized) {
      case 'en progreso':
      case 'en curso':
      case 'in progress':
      case 'iniciado':
        return t.jobStatusStarted;
      case 'completo':
      case 'completado':
      case 'completed':
      case 'complete':
      case 'finalizado':
      case 'finalizada':
      case 'finalized':
        return t.jobStatusFinished;
      case 'pendiente':
      case 'pending':
      case 'en espera':
        return t.jobStatusOnHold;
      case 'cancelado':
      case 'cancelada':
      case 'cancelled':
      case 'canceled':
        return t.jobStatusCancelled;
      case 'cerrado':
        return t.jobStatusClosed;
      default:
        return status;
    }
  }

  bool _isCompletedStatus(String status) {
    final normalized = _normalizeStatus(status);
    return normalized == 'completo' ||
        normalized == 'completado' ||
        normalized == 'completed' ||
        normalized == 'complete' ||
        normalized == 'finalizado' ||
        normalized == 'finalizada' ||
        normalized == 'finalized' ||
        normalized == 'cerrado' ||
        normalized == 'cancelado' ||
        normalized == 'cancelada' ||
        normalized == 'cancelled' ||
        normalized == 'canceled';
  }

  bool _isPendingStatus(String status) {
    final normalized = _normalizeStatus(status);
    return normalized == 'pendiente' ||
        normalized == 'pending' ||
        normalized == 'en espera';
  }

  bool _isInProgressStatus(String status) {
    final normalized = _normalizeStatus(status);
    return normalized == 'en progreso' ||
        normalized == 'en curso' ||
        normalized == 'in progress' ||
        normalized == 'iniciado';
  }

  /// Devuelve un color para el estado de un trabajo.  Se extrae de la
  /// función privada de la clase original para reutilizar en la
  /// sección de trabajos por fecha.
  Color _statusColor(String status) {
    // Normalizamos el estado para capturar variantes con guiones bajos
    // y minúsculas/mayúsculas en distintos idiomas.
    final normalized = _normalizeStatus(status);
    switch (normalized) {
      case 'en progreso':
      case 'en curso':
      case 'in progress':
      case 'iniciado':
        return Colors.orange;
      case 'completo':
      case 'completado':
      case 'completed':
      case 'complete':
      case 'finalizado':
      case 'finalizada':
      case 'finalized':
        return Colors.green;
      case 'pendiente':
      case 'pending':
      case 'en espera':
        return Theme.of(context).primaryColor;
      case 'cancelado':
      case 'cancelada':
      case 'cancelled':
      case 'canceled':
        return Colors.red;
      case 'cerrado':
        return Colors.grey.shade700;
      default:
        return Colors.grey;
    }
  }

  /// Muestra detalles para una métrica seleccionada en un fondo modal.
  /// Dependiendo de [metric] se calculan datos a partir del ViewModel y
  /// se presentan en una lista o tabla.  Las métricas soportadas son
  /// "Trabajos Hoy", "Horas Registradas", "Trabajos Completados" y
  /// "Pendientes".  La función se encarga de filtrar por rol para
  /// mostrar sólo los datos relevantes del usuario actual cuando
  /// corresponde.
  void _showMetricDetails(String metric) {
    final t = AppLocalizations.of(context)!;
    // Obtener los trabajos asignados y fusionarlos con el catálogo para
    // disponer de títulos, clientes y costos.  La métrica ya no se
    // basa en el catálogo de trabajos, pues el estado vive en las
    // asignaciones.  Convertimos las asignaciones a trabajos
    // utilizables por los widgets existentes.
    final asignadosVM = context.read<TrabajosAsignadosViewModel>();
    final trabajosVM = context.read<TrabajosViewModel>();
    final clientesVM = context.read<ClientesViewModel>();
    final asignados = asignadosVM.trabajos;
    final converted = _mapAsignacionesToTrabajos(
      asignados,
      trabajosVM.trabajos,
    );
    // Filtrar por técnico si el usuario tiene rol de técnico.
    final relevant = widget.role == 'PERF_TEC'
        ? converted
              .where((t) => t.empleadosAsignados.contains(widget.userName))
              .toList()
        : converted;
    // Comparar contra la traducción para soportar múltiples idiomas.
    if (metric == t.jobsTodayMetric) {
      final today = DateTime.now();
      final jobsToday = relevant
          .where(
            (t) =>
                t.fechaInicio.year == today.year &&
                t.fechaInicio.month == today.month &&
                t.fechaInicio.day == today.day,
          )
          .toList();
      _showJobsModal(
        title: t.jobsTodayMetric,
        jobs: jobsToday,
        showStatusFilter: true,
        showClientFilter: true,
        showTechnicianFilter: true,
      );
      return;
    }
    if (metric == t.completedJobsMetric) {
      final completed = relevant
          .where((t) => _isCompletedStatus(t.estado))
          .toList();
      _showJobsModal(
        title: t.completedJobsMetric,
        jobs: completed,
        showStatusFilter: false,
        showClientFilter: true,
        showTechnicianFilter: true,
      );
      return;
    }
    if (metric == t.pendingJobsMetric) {
      final pending = relevant
          .where(
            (t) => _isPendingStatus(t.estado) || _isInProgressStatus(t.estado),
          )
          .toList();
      _showJobsModal(
        title: t.pendingJobsMetric,
        jobs: pending,
        showStatusFilter: false,
        showClientFilter: true,
        showTechnicianFilter: true,
      );
      return;
    }
    if (metric == t.registeredHoursMetric) {
      // Agrupar actividades por técnico
      final Map<String, List<dynamic>> actividadesPorTecnico = {};
      final actividadesVM = context.read<ActividadesViewModel>();
      final actividadesMap = actividadesVM.actividadesPorAsignacion;

      actividadesMap.forEach((id, acts) {
        for (final a in acts) {
          // Fix: Compare tecnicoId (ID) with userId (ID), not userName (Name).
          if (widget.role == 'PERF_TEC' && a.tecnicoId != widget.userId) {
            continue;
          }
          // Filtrar actividades que no pertenecen a la empresa actual
          if (a.empresaId != widget.empresaId) {
            continue;
          }
          actividadesPorTecnico.putIfAbsent(a.empleadoId, () => []).add(a);
        }
      });

      final usuariosVM = context.read<UsuariosViewModel>();
      final technicians = actividadesPorTecnico.keys.map((id) {
        final user = usuariosVM.usuarios.firstWhere(
          (u) => u.id == id,
          orElse: () => Usuario(
            id: '',
            authUid: '',
            nombre: id,
            email: '',
            idEmpresa: '',
            perfilId: '',
          ),
        );
        return user.nombre;
      }).toSet();

      final Set<String> selectedTechnicians = {};

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        enableDrag: false,
        isDismissible: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setStateModal) {
              final t = AppLocalizations.of(context)!;
              final locale = t.localeName;
              final dateFormatter = DateFormat.yMd(locale);
              final allValue = t.allOption;
              Map<String, List<dynamic>> getFilteredActivities() {
                if (selectedTechnicians.isEmpty) {
                  return actividadesPorTecnico;
                }
                return Map<String, List<dynamic>>.fromEntries(
                  actividadesPorTecnico.entries.where((e) {
                    final user = usuariosVM.usuarios.firstWhere(
                      (u) => u.id == e.key,
                      orElse: () => Usuario(
                        id: '',
                        authUid: '',
                        nombre: e.key,
                        email: '',
                        idEmpresa: '',
                        perfilId: '',
                      ),
                    );
                    return selectedTechnicians.contains(user.nombre);
                  }),
                );
              }

              final filteredActivities = getFilteredActivities();

              return SafeArea(
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.85,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t.registeredHoursMetric,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ExpansionTile(
                                  title: Text(t.filterByTechnician),
                                  children: [
                                    const SizedBox(height: 8),
                                    if (technicians.isNotEmpty)
                                      DropdownSearch<String>(
                                        items: (filter, _) {
                                          final all = [
                                            allValue,
                                            ...technicians,
                                          ];
                                          if (filter.isEmpty) {
                                            return all;
                                          }
                                          final f = filter.toLowerCase();
                                          return all
                                              .where(
                                                (e) =>
                                                    e.toLowerCase().contains(f),
                                              )
                                              .toList();
                                        },
                                        selectedItem:
                                            selectedTechnicians.isEmpty
                                            ? allValue
                                            : selectedTechnicians.first,
                                        decoratorProps: DropDownDecoratorProps(
                                          decoration: InputDecoration(
                                            labelText: t.technicianLabel,
                                          ),
                                        ),
                                        popupProps: const PopupProps.menu(
                                          showSearchBox: true,
                                        ),
                                        onChanged: (value) {
                                          setStateModal(() {
                                            selectedTechnicians.clear();
                                            if (value != null &&
                                                value != allValue) {
                                              selectedTechnicians.add(value);
                                            }
                                          });
                                        },
                                      ),
                                    const SizedBox(height: 16),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (filteredActivities.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Text(t.noHoursRegistered),
                                  )
                                else
                                  ListView(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    children: filteredActivities.entries.map((
                                      entry,
                                    ) {
                                      final activities = entry.value;
                                      double totalHours = 0;
                                      for (var a in activities) {
                                        totalHours += a.horasTrabajadas;
                                      }
                                      final hoursStr =
                                          totalHours ==
                                              totalHours.roundToDouble()
                                          ? totalHours.toStringAsFixed(0)
                                          : totalHours.toStringAsFixed(1);

                                      // Resolver nombre para mostrar en la lista
                                      final user = usuariosVM.usuarios
                                          .firstWhere(
                                            (u) => u.id == entry.key,
                                            orElse: () => Usuario(
                                              id: '',
                                              authUid: '',
                                              nombre: entry.key,
                                              email: '',
                                              idEmpresa: '',
                                              perfilId: '',
                                            ),
                                          );

                                      return ExpansionTile(
                                        leading: const Icon(Icons.access_time),
                                        title: Text(
                                          '${t.technicianPrefix}${user.nombre}',
                                        ),
                                        subtitle: Text(
                                          '${t.hoursPrefix}$hoursStr',
                                        ),
                                        children: activities.map<Widget>((a) {
                                          final dateStr = dateFormatter.format(
                                            a.fechaActividad,
                                          );
                                          final hStr =
                                              a.horasTrabajadas ==
                                                  a.horasTrabajadas
                                                      .roundToDouble()
                                              ? a.horasTrabajadas
                                                    .toStringAsFixed(0)
                                              : a.horasTrabajadas
                                                    .toStringAsFixed(1);

                                          // Resolve Job Object and Title
                                          Trabajo? jobObject;
                                          String jobTitle = t.jobNotFoundLabel;

                                          try {
                                            // 1. Try to find in catalog
                                            jobObject = trabajosVM.trabajos
                                                .firstWhere(
                                                  (t) => t.id == a.trabajoId,
                                                );
                                            jobTitle = jobObject.titulo;
                                          } catch (_) {
                                            // 2. Try to find in assignments
                                            try {
                                              final assign = asignadosVM
                                                  .trabajos
                                                  .firstWhere(
                                                    (asg) =>
                                                        asg.trabajoId ==
                                                            a.trabajoId ||
                                                        asg.id == a.trabajoId,
                                                  );
                                              jobTitle = assign.tituloTrabajo;
                                              // Convert assignment to Trabajo for navigation
                                              final convertedList =
                                                  _mapAsignacionesToTrabajos([
                                                    assign,
                                                  ], trabajosVM.trabajos);
                                              if (convertedList.isNotEmpty) {
                                                jobObject = convertedList.first;
                                              }
                                            } catch (__) {
                                              jobTitle =
                                                  '${t.jobIdPrefix}${a.trabajoId}';
                                            }
                                          }

                                          // Resolve Client Name
                                          String clientName = '';
                                          if (a.clienteId.isNotEmpty) {
                                            try {
                                              final client = clientesVM.clientes
                                                  .firstWhere(
                                                    (c) => c.id == a.clienteId,
                                                  );
                                              clientName = client.nombre;
                                            } catch (_) {
                                              clientName =
                                                  '${t.clientIdPrefix}${a.clienteId}';
                                            }
                                          }

                                          return GestureDetector(
                                            onTap: jobObject != null
                                                ? () {
                                                    Navigator.of(context).push(
                                                      MaterialPageRoute(
                                                        builder: (context) =>
                                                            JobDetailPage(
                                                              job: jobObject!,
                                                              userName: widget
                                                                  .userName,
                                                              role: widget.role,
                                                            ),
                                                      ),
                                                    );
                                                  }
                                                : null,
                                            child: Container(
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 6,
                                                    horizontal: 16,
                                                  ),
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: Colors.grey[50],
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: Colors.grey.shade200,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withAlpha(8),
                                                    blurRadius: 4,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Text(
                                                        dateStr,
                                                        style: TextStyle(
                                                          color:
                                                              Colors.grey[600],
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 8,
                                                              vertical: 4,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: Colors
                                                              .green
                                                              .shade50,
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                6,
                                                              ),
                                                          border: Border.all(
                                                            color: Colors
                                                                .green
                                                                .shade100,
                                                          ),
                                                        ),
                                                        child: Text(
                                                          t.hoursValueShort(
                                                            hStr,
                                                          ),
                                                          style: TextStyle(
                                                            color: Colors
                                                                .green
                                                                .shade700,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    jobTitle,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 15,
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                  if (clientName
                                                      .isNotEmpty) ...[
                                                    const SizedBox(height: 4),
                                                    Row(
                                                      children: [
                                                        Icon(
                                                          Icons.business,
                                                          size: 14,
                                                        ),
                                                        const SizedBox(
                                                          width: 4,
                                                        ),
                                                        Text(
                                                          clientName,
                                                          style: TextStyle(
                                                            color: Theme.of(
                                                              context,
                                                            ).primaryColor,
                                                            fontSize: 13,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                  const SizedBox(height: 8),
                                                  const Divider(height: 16),
                                                  Text(
                                                    a.descripcion,
                                                    style: const TextStyle(
                                                      fontSize: 14,
                                                      color: Colors.black87,
                                                      height: 1.3,
                                                    ),
                                                  ),
                                                  if (a.notas.isNotEmpty) ...[
                                                    const SizedBox(height: 8),
                                                    Container(
                                                      width: double.infinity,
                                                      padding:
                                                          const EdgeInsets.all(
                                                            8,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: Colors
                                                            .yellow
                                                            .shade50,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              6,
                                                            ),
                                                        border: Border.all(
                                                          color: Colors
                                                              .yellow
                                                              .shade100,
                                                        ),
                                                      ),
                                                      child: Text(
                                                        '${t.notesPrefix}${a.notas}',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontStyle:
                                                              FontStyle.italic,
                                                          color: Colors
                                                              .brown
                                                              .shade700,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      );
                                    }).toList(),
                                  ),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
      return;
    }
  }

  /// Muestra un modal con los trabajos asignados para una fecha
  /// concreta.  Se encarga de filtrar los trabajos por el rango
  /// correspondiente y por el rol del usuario (técnico u otros).
  void _showJobsForDate(DateTime date) {
    final t = AppLocalizations.of(context)!;
    final locale = t.localeName;
    // Obtener trabajos asignados convertidos a trabajos del catálogo
    final asignadosVM = context.read<TrabajosAsignadosViewModel>();
    final trabajosVM = context.read<TrabajosViewModel>();
    final asignados = asignadosVM.trabajos;
    final converted = _mapAsignacionesToTrabajos(
      asignados,
      trabajosVM.trabajos,
    );
    final selectedDay = DateTime(date.year, date.month, date.day);
    final jobsForDate = converted.where((t) {
      final start = DateTime(
        t.fechaInicio.year,
        t.fechaInicio.month,
        t.fechaInicio.day,
      );
      final end = DateTime(t.fechaFin.year, t.fechaFin.month, t.fechaFin.day);
      final fallsOnDate =
          selectedDay.compareTo(start) >= 0 && selectedDay.compareTo(end) <= 0;
      if (widget.role == 'PERF_TEC') {
        return fallsOnDate && t.empleadosAsignados.contains(widget.userName);
      }
      return fallsOnDate;
    }).toList();
    // Guardar en el estado la lista de trabajos para la fecha seleccionada.
    // Ya no se muestra una lista debajo del calendario; se utiliza
    // internamente (p. ej., para métricas o posibles futuras
    // funcionalidades).
    final formattedDate = DateFormat.yMd(locale).format(selectedDay);
    // Mostrar el modal y, al cerrarse, limpiar la selección y la lista de trabajos.
    _showJobsModal(
      title: t.jobsForDateTitle(formattedDate),
      jobs: jobsForDate,
      showStatusFilter: true,
      showClientFilter: true,
      showTechnicianFilter: true,
    ).whenComplete(() {
      if (mounted) {
        setState(() {
          _selectedDate = null;
        });
      }
    });
  }

  /// Despliega un modal de lista de trabajos con filtros en forma de
  /// acordeón.  Este método se utiliza tanto para mostrar los
  /// trabajos de una fecha seleccionada como para los detalles de
  /// métricas basadas en trabajos.  Los filtros de cliente,
  /// técnico y estado pueden habilitarse o deshabilitarse según
  /// corresponda en cada caso.
  Future<void> _showJobsModal({
    required String title,
    required List<Trabajo> jobs,
    bool showStatusFilter = true,
    bool showClientFilter = true,
    bool showTechnicianFilter = true,
  }) {
    final t = AppLocalizations.of(context)!;
    final locale = t.localeName;
    final dateFormatter = DateFormat.yMd(locale);
    final timeFormatter = DateFormat.Hm(locale);
    final allValue = t.allOption;

    // Conjuntos con las opciones de filtros disponibles.
    final clients = <String>{};
    final technicians = <String>{};
    final statuses = <String>{};
    // Acceder al ViewModel de usuarios una sola vez para convertir ids a nombres.
    final usuariosVM = context.read<UsuariosViewModel>();
    for (final job in jobs) {
      clients.add(job.cliente);
      clients.addAll(job.clientesAsignados);
      // Convertir cada id de técnico a su nombre
      for (final techId in job.empleadosAsignados) {
        final user = usuariosVM.usuarios.firstWhere(
          (u) => u.id == techId,
          orElse: () => Usuario(
            id: '',
            authUid: '',
            nombre: techId,
            email: '',
            idEmpresa: '',
            perfilId: '',
          ),
        );
        final nombre = user.nombre;
        technicians.add(nombre);
      }
      statuses.add(_normalizeStatus(job.estado));
    }
    // Conjuntos de filtros seleccionados.  Al usar variables
    // definidas fuera del builder, estas persistirán entre
    // reconstrucciones dentro del modal.
    final Set<String> selectedClients = {};
    final Set<String> selectedTechnicians = {};
    final Set<String> selectedStatuses = {};
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      isDismissible: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            // Filtrar la lista de trabajos según los filtros seleccionados
            final usuariosVMLocal = context.read<UsuariosViewModel>();
            final filtered = jobs.where((job) {
              final clientOk =
                  selectedClients.isEmpty ||
                  selectedClients.contains(job.cliente) ||
                  job.clientesAsignados.any((c) => selectedClients.contains(c));
              final techOk =
                  selectedTechnicians.isEmpty ||
                  job.empleadosAsignados.any((id) {
                    final u = usuariosVMLocal.usuarios.firstWhere(
                      (user) => user.id == id,
                      orElse: () => Usuario(
                        id: '',
                        authUid: '',
                        nombre: id,
                        email: '',
                        idEmpresa: '',
                        perfilId: '',
                      ),
                    );
                    final nombre = u.nombre;
                    return selectedTechnicians.contains(nombre);
                  });
              final statusOk =
                  selectedStatuses.isEmpty ||
                  selectedStatuses.contains(_normalizeStatus(job.estado));
              return clientOk && techOk && statusOk;
            }).toList();

            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.85,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 16,
                    right: 16,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                  ),
                  child: Column(
                    children: [
                      // Encabezado con título y botón de cierre
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
                      // Contenido scrollable: filtros y lista
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Filtros agrupados en acordeón
                              ExpansionTile(
                                title: Text(t.filtersTitle),
                                children: [
                                  const SizedBox(height: 8),

                                  // ===== FILTRO POR ESTADO =====
                                  if (showStatusFilter && statuses.isNotEmpty)
                                    DropdownSearch<String>(
                                      items: (filter, _) {
                                        final all = [allValue, ...statuses];
                                        final f = filter.toLowerCase();
                                        if (f.isEmpty) return all;
                                        return all.where((e) {
                                          final label = e == allValue
                                              ? allValue
                                              : _localizedStatusLabel(
                                                  e,
                                                  t,
                                                ).toLowerCase();
                                          return label.contains(f) ||
                                              e.toLowerCase().contains(f);
                                        }).toList();
                                      },
                                      itemAsString: (item) {
                                        if (item == allValue) return allValue;
                                        return _localizedStatusLabel(item, t);
                                      },
                                      selectedItem: selectedStatuses.isEmpty
                                          ? allValue
                                          : selectedStatuses.first,
                                      decoratorProps: DropDownDecoratorProps(
                                        decoration: InputDecoration(
                                          labelText: t.statusLabel,
                                        ),
                                      ),
                                      popupProps: const PopupProps.menu(
                                        showSearchBox: true,
                                      ),
                                      onChanged: (value) {
                                        setStateModal(() {
                                          selectedStatuses.clear();
                                          if (value != null &&
                                              value != allValue) {
                                            selectedStatuses.add(value);
                                          }
                                        });
                                      },
                                    ),

                                  const SizedBox(height: 12),

                                  // ===== FILTRO POR CLIENTE =====
                                  if (showClientFilter && clients.isNotEmpty)
                                    DropdownSearch<String>(
                                      items: (filter, _) {
                                        final all = [allValue, ...clients];
                                        if (filter.isEmpty) {
                                          return all;
                                        }
                                        final f = filter.toLowerCase();
                                        return all
                                            .where(
                                              (e) =>
                                                  e.toLowerCase().contains(f),
                                            )
                                            .toList();
                                      },
                                      selectedItem: selectedClients.isEmpty
                                          ? allValue
                                          : selectedClients.first,
                                      decoratorProps: DropDownDecoratorProps(
                                        decoration: InputDecoration(
                                          labelText: t.clientLabel,
                                        ),
                                      ),
                                      popupProps: const PopupProps.menu(
                                        showSearchBox: true,
                                      ),
                                      onChanged: (value) {
                                        setStateModal(() {
                                          selectedClients.clear();
                                          if (value != null &&
                                              value != allValue) {
                                            selectedClients.add(value);
                                          }
                                        });
                                      },
                                    ),

                                  const SizedBox(height: 12),

                                  // ===== FILTRO POR TÉCNICO =====
                                  if (showTechnicianFilter &&
                                      technicians.isNotEmpty)
                                    DropdownSearch<String>(
                                      items: (filter, _) {
                                        final all = [allValue, ...technicians];
                                        if (filter.isEmpty) {
                                          return all;
                                        }
                                        final f = filter.toLowerCase();
                                        return all
                                            .where(
                                              (e) =>
                                                  e.toLowerCase().contains(f),
                                            )
                                            .toList();
                                      },
                                      selectedItem: selectedTechnicians.isEmpty
                                          ? allValue
                                          : selectedTechnicians.first,
                                      decoratorProps: DropDownDecoratorProps(
                                        decoration: InputDecoration(
                                          labelText: t.technicianLabel,
                                        ),
                                      ),
                                      popupProps: const PopupProps.menu(
                                        showSearchBox: true,
                                      ),
                                      onChanged: (value) {
                                        setStateModal(() {
                                          selectedTechnicians.clear();
                                          if (value != null &&
                                              value != allValue) {
                                            selectedTechnicians.add(value);
                                          }
                                        });
                                      },
                                    ),

                                  const SizedBox(height: 16),
                                ],
                              ),

                              const SizedBox(height: 8),
                              if (filtered.isEmpty)
                                Text(t.noJobsFilterMessage)
                              else
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: filtered.length,
                                  itemBuilder: (context, index) {
                                    final job = filtered[index];
                                    final clientNames =
                                        job.clientesAsignados.isNotEmpty
                                        ? job.clientesAsignados.join(', ')
                                        : job.cliente;
                                    final dateRange =
                                        '${dateFormatter.format(job.fechaInicio)} - ${dateFormatter.format(job.fechaFin)}';
                                    final timeRange =
                                        '${timeFormatter.format(job.fechaInicio)} - ${timeFormatter.format(job.fechaFin)}';
                                    final secondaryText =
                                        widget.role == 'PERF_ADMIN'
                                        ? '\$${job.costo.toStringAsFixed(2)}'
                                        : widget.role == 'PERF_TEC'
                                        ? dateRange
                                        : timeRange;
                                    final usuariosModal = context
                                        .read<UsuariosViewModel>();
                                    final techNames =
                                        job.empleadosAsignados.isNotEmpty
                                        ? job.empleadosAsignados
                                              .map((id) {
                                                final u = usuariosModal.usuarios
                                                    .firstWhere(
                                                      (user) => user.id == id,
                                                      orElse: () => Usuario(
                                                        id: '',
                                                        authUid: '',
                                                        nombre: id,
                                                        email: '',
                                                        idEmpresa: '',
                                                        perfilId: '',
                                                      ),
                                                    );
                                                return u.nombre;
                                              })
                                              .join(', ')
                                        : '';
                                    return ListTile(
                                      leading: const Icon(Icons.work_outline),
                                      title: Text(job.titulo),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            clientNames.isNotEmpty
                                                ? clientNames
                                                : t.withoutClient,
                                          ),
                                          Text(
                                            secondaryText,
                                            style: TextStyle(
                                              color: widget.role == 'PERF_ADMIN'
                                                  ? Colors.green
                                                  : null,
                                              fontWeight:
                                                  widget.role == 'PERF_ADMIN'
                                                  ? FontWeight.bold
                                                  : null,
                                            ),
                                          ),
                                          if (techNames.isNotEmpty)
                                            Text(
                                              '${t.techniciansPrefix}$techNames',
                                            ),
                                        ],
                                      ),
                                      trailing: Chip(
                                        label: Text(
                                          _localizedStatusLabel(job.estado, t),
                                        ),
                                        backgroundColor: _statusColor(
                                          job.estado,
                                        ),
                                      ),
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => JobDetailPage(
                                              job: job,
                                              role: widget.role,
                                              userName: widget.userName,
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Botón para administradores que navega a la lista completa de
  /// problemas reportados.  En lugar de abrir un diálogo local,
  /// redirige a la [ProblemsPage] para consultar todos los
  /// problemas pendientes.
  // _buildAdminProblemsButton quedó sin uso tras la refactorización que
  // centraliza la navegación a la página de problemas. Se ha
  // eliminado el contenido de este método para evitar advertencias de
  // "unused_element". Si en el futuro se necesita un botón de
  // administración específico, puede reintroducirse aquí.
  // ignore: unused_element
  Widget _buildAdminProblemsButton(BuildContext context) {
    return const SizedBox.shrink();
  }

  /// Four metric cards laid out in a 2×2 grid.
  Widget _buildMetricsGrid() {
    // Calcular métricas utilizando los trabajos asignados.  Se fusionan
    // las asignaciones con el catálogo para disponer de información
    // descriptiva y luego se filtra por técnico cuando corresponde.
    final asignadosVM = context.watch<TrabajosAsignadosViewModel>();
    final trabajosVM = context.watch<TrabajosViewModel>();
    final asignados = asignadosVM.trabajos;
    final converted = _mapAsignacionesToTrabajos(
      asignados,
      trabajosVM.trabajos,
    );
    final relevantJobs = widget.role == 'PERF_TEC'
        ? converted
              .where((t) => t.empleadosAsignados.contains(widget.userName))
              .toList()
        : converted;
    final jobsToday = relevantJobs.where((t) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final start = DateTime(
        t.fechaInicio.year,
        t.fechaInicio.month,
        t.fechaInicio.day,
      );
      final end = DateTime(t.fechaFin.year, t.fechaFin.month, t.fechaFin.day);
      return today.compareTo(start) >= 0 && today.compareTo(end) <= 0;
    }).toList();
    final completedJobs = relevantJobs
        .where((t) => _isCompletedStatus(t.estado))
        .toList();
    final pendingJobs = relevantJobs
        .where(
          (t) => _isPendingStatus(t.estado) || _isInProgressStatus(t.estado),
        )
        .toList();
    // Calcular horas registradas a partir de actividades asignadas.
    double totalHoras = 0.0;
    final actividadesVM = context.watch<ActividadesViewModel>();
    final activitiesMap = actividadesVM.actividadesPorAsignacion;
    activitiesMap.forEach((jobId, acts) {
      for (final a in acts) {
        if (widget.role == 'PERF_TEC') {
          if (a.tecnicoId == widget.userId) {
            totalHoras += a.horasTrabajadas;
          }
        } else {
          totalHoras += a.horasTrabajadas;
        }
      }
    });

    String horasStr;
    if (totalHoras == totalHoras.roundToDouble()) {
      horasStr = totalHoras.toStringAsFixed(0);
    } else {
      horasStr = totalHoras.toStringAsFixed(1);
    }

    return GridView.count(
      crossAxisCount: 2,
      // Ajustar el aspect ratio para hacer las tarjetas más anchas
      // que altas, pero con suficiente altura para textos largos.
      childAspectRatio: 1.5,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _MetricCard(
          title: AppLocalizations.of(context)!.jobsTodayMetric,
          value: '${jobsToday.length}',
          color: Theme.of(context).primaryColor,
          // Pasar el texto traducido como identificador de métrica.  Esto permite
          // que el método _showMetricDetails compare contra el valor
          // traducido y funcione independientemente del idioma seleccionado.
          onTap: () =>
              _showMetricDetails(AppLocalizations.of(context)!.jobsTodayMetric),
        ),
        _MetricCard(
          title: AppLocalizations.of(context)!.registeredHoursMetric,
          value: horasStr,
          color: Colors.green,
          onTap: () => _showMetricDetails(
            AppLocalizations.of(context)!.registeredHoursMetric,
          ),
        ),
        _MetricCard(
          title: AppLocalizations.of(context)!.completedJobsMetric,
          value: '${completedJobs.length}',
          color: Theme.of(context).primaryColor,
          onTap: () => _showMetricDetails(
            AppLocalizations.of(context)!.completedJobsMetric,
          ),
        ),
        _MetricCard(
          title: AppLocalizations.of(context)!.pendingJobsMetric,
          value: '${pendingJobs.length}',
          color: Colors.orange,
          onTap: () => _showMetricDetails(
            AppLocalizations.of(context)!.pendingJobsMetric,
          ),
        ),
      ],
    );
  }

  /// Calendar heading and a basic placeholder grid for dates.
  Widget _buildCalendarSection(BuildContext context) {
    // Lista de nombres de los meses en español.
    final locale = Localizations.localeOf(context).toString();
    final TextStyle? headingStyle = Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold);
    final monthLabel = DateFormat.yMMMM(locale).format(_currentMonth);

    // Calcular los días del mes y las celdas necesarias para construir
    // el calendario.  Cada fila tiene siete columnas (lunes‑domingo).
    final firstDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    );
    final daysInMonth = DateUtils.getDaysInMonth(
      _currentMonth.year,
      _currentMonth.month,
    );
    // Convertir weekday (lunes=1..domingo=7) a índice basado en lunes=0.
    int startIndex = firstDayOfMonth.weekday - 1;
    if (startIndex < 0) startIndex = 0;
    final List<DateTime?> cells = [];
    // Añadir celdas vacías para el inicio de la semana.
    for (int i = 0; i < startIndex; i++) {
      cells.add(null);
    }
    // Añadir cada día del mes.
    for (int d = 1; d <= daysInMonth; d++) {
      cells.add(DateTime(_currentMonth.year, _currentMonth.month, d));
    }
    // Rellenar el resto para completar semanas completas (42 celdas máximo).
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    // Función auxiliar para renderizar una celda del calendario.
    Widget buildCell(DateTime? date) {
      final bool isSelected =
          _selectedDate != null &&
          date != null &&
          date.year == _selectedDate!.year &&
          date.month == _selectedDate!.month &&
          date.day == _selectedDate!.day;
      // Obtener lista de trabajos que abarcan esta fecha para
      // colorear la celda con franjas.  Ahora utilizamos las
      // asignaciones convertidas a trabajos para asegurar que
      // consideramos el estado y las fechas correctas.  Filtramos
      // por técnico si el rol es de técnico.
      final List<Trabajo> jobsOnDate = [];
      if (date != null) {
        final asignadosVM = context.watch<TrabajosAsignadosViewModel>();
        final trabajosVM = context.watch<TrabajosViewModel>();
        final asignaciones = asignadosVM.trabajos;
        final converted = _mapAsignacionesToTrabajos(
          asignaciones,
          trabajosVM.trabajos,
        );
        final List<Trabajo> trabajos = widget.role == 'PERF_TEC'
            ? converted
                  .where((t) => t.empleadosAsignados.contains(widget.userName))
                  .toList()
            : converted;
        final d = DateTime(date.year, date.month, date.day);
        for (final t in trabajos) {
          final start = DateTime(
            t.fechaInicio.year,
            t.fechaInicio.month,
            t.fechaInicio.day,
          );
          final end = DateTime(
            t.fechaFin.year,
            t.fechaFin.month,
            t.fechaFin.day,
          );
          if (d.compareTo(start) >= 0 && d.compareTo(end) <= 0) {
            jobsOnDate.add(t);
          }
        }
      }
      // Seleccionar hasta cuatro trabajos para pintar franjas; si hay más
      // se omiten los adicionales.
      final stripes = jobsOnDate.length > 4
          ? jobsOnDate.sublist(0, 4)
          : jobsOnDate;
      return GestureDetector(
        onTap: date == null
            ? null
            : () {
                // Al seleccionar una fecha, actualizamos la selección
                // y limpiamos la lista de trabajos del día anterior.  Si
                // posteriormente detectamos trabajos, se asignará de nuevo
                // en `_showJobsForDate`.
                setState(() {
                  _selectedDate = date;
                });
                // Si hay trabajos en la fecha, mostrar el modal de trabajos;
                // dentro de este método se asignan `_selectedDateJobs` y se
                // gestionará la limpieza al cerrar el modal.
                if (jobsOnDate.isNotEmpty) {
                  _showJobsForDate(date);
                }
              },
        child: Container(
          height: 40,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: isSelected
                ? Border.all(color: Theme.of(context).primaryColor, width: 2)
                : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Dibujar franjas horizontales de colores detrás del número
              if (stripes.isNotEmpty)
                Positioned.fill(
                  child: Row(
                    children: [
                      // Para cada trabajo seleccionado, crear un segmento horizontal con
                      // color específico.  Usamos List.generate para evitar problemas
                      // de cierre de paréntesis en los bucles for.
                      ...List.generate(stripes.length, (i) {
                        return Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              // `withOpacity` está deprecado.  Usamos `withAlpha` con
                              // valores enteros para la opacidad (0–255).
                              color: _colorForJob(
                                stripes[i].id,
                              ).withAlpha(isSelected ? 128 : 77),
                              borderRadius: BorderRadius.horizontal(
                                left: i == 0
                                    ? const Radius.circular(8)
                                    : Radius.zero,
                                right: i == stripes.length - 1
                                    ? const Radius.circular(8)
                                    : Radius.zero,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              // Etiqueta de número de trabajos (tooltip).  Se muestra
              // únicamente cuando hay más de un trabajo para la fecha.
              if (jobsOnDate.length > 1 && date != null)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${jobsOnDate.length}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              // Número del día
              Center(
                child: Text(
                  date != null ? '${date.day}' : '',
                  style: TextStyle(
                    fontWeight: FontWeight.normal,
                    color: date != null ? Colors.black : Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(monthLabel, style: headingStyle),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () {
                    setState(() {
                      _currentMonth = DateTime(
                        _currentMonth.year,
                        _currentMonth.month - 1,
                        1,
                      );
                      // Al cambiar de mes se elimina la selección de fecha
                      // y se limpia la lista de trabajos asociados.
                      _selectedDate = null;
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () {
                    setState(() {
                      _currentMonth = DateTime(
                        _currentMonth.year,
                        _currentMonth.month + 1,
                        1,
                      );
                      // Limpiar la fecha seleccionada y la lista de trabajos
                      _selectedDate = null;
                    });
                  },
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Encabezados de días de la semana (lunes a domingo)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Center(
                child: Text(DateFormat.E(locale).format(DateTime(2024, 1, 1))),
              ),
            ), // Monday
            Expanded(
              child: Center(
                child: Text(DateFormat.E(locale).format(DateTime(2024, 1, 2))),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(DateFormat.E(locale).format(DateTime(2024, 1, 3))),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(DateFormat.E(locale).format(DateTime(2024, 1, 4))),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(DateFormat.E(locale).format(DateTime(2024, 1, 5))),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(DateFormat.E(locale).format(DateTime(2024, 1, 6))),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(DateFormat.E(locale).format(DateTime(2024, 1, 7))),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Construcción de las filas del calendario
        Table(
          border: TableBorder.symmetric(
            inside: const BorderSide(color: Colors.transparent),
          ),
          children: [
            for (int i = 0; i < cells.length; i += 7)
              TableRow(
                children: [for (int j = 0; j < 7; j++) buildCell(cells[i + j])],
              ),
          ],
        ),
      ],
    );
  }

  /// Helper to build a row for the calendar table.
  // Este método ya no se utiliza. Se mantiene un stub para evitar
  // advertencias por elemento no utilizado. Devuelve una fila vacía
  // sin celdas interactivas.
  // ignore: unused_element
  // ignore: unused_element
  TableRow _buildCalendarRow(List<String> cells, {bool header = false}) {
    if (header) {
      // Placeholder to avoid unused parameter warning.
    }
    // Genera una fila vac?a con tantas celdas como elementos tenga la lista.
    return TableRow(children: [for (var _ in cells) const SizedBox.shrink()]);
  }

  /// Section listing today’s jobs with status badges and actions.

  /// Section of quick action buttons.
  // ignore: unused_element
  Widget _buildQuickActionsSection(BuildContext context) {
    final TextStyle? sectionTitleStyle = Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context)!.quickActionsTitle,
          style: sectionTitleStyle,
        ),
        const SizedBox(height: 8),
        // Removed "Registrar Llegada" action (admins/technicians no longer track arrivals).
        _ActionButton(
          label: AppLocalizations.of(context)!.reportProblemAction,
          color: Colors.red,
          // Al presionar se muestra un diálogo reutilizable para reportar
          // problemas (DialogoReporteProblema) que gestiona el formulario.
          onTap: () {
            // Capturar viewmodels y datos antes de abrir el diálogo para
            // evitar usar context después de operaciones async.
            final trabajosVM = context.read<TrabajosViewModel>();
            final gastosVM = context.read<GastosViewModel>();
            final problemasVM = context.read<ProblemasViewModel>();
            final jobs = trabajosVM.trabajos;
            final gastos = gastosVM.gastos;
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              enableDrag: false,
              builder: (_) => DialogoReporteProblema(
                userName: widget.userName,
                role: widget.role,
                jobs: jobs,
                gastos: gastos,
                onSave: (problem) {
                  problemasVM.agregar(problem);
                },
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        // Technicians register material expenses; other roles keep the original button.
        if (widget.role == 'PERF_TEC') ...[
          _ActionButton(
            label: AppLocalizations.of(context)!.registerMaterialsAction,
            color: Theme.of(context).primaryColor,
            onTap: _showRegisterMaterialExpenseDialog,
          ),
          const SizedBox(height: 6),
        ] else ...[
          _ActionButton(
            label: AppLocalizations.of(context)!.requestMaterialsAction,
            color: Theme.of(context).primaryColor,
            onTap: () {},
          ),
          const SizedBox(height: 6),
        ],
        // Removed "Ver Historial" action.
        // Only administrators can view the list of reported problems.
        if (widget.role == 'PERF_ADMIN') ...[
          _ActionButton(
            label: AppLocalizations.of(context)!.viewProblemsAction,
            color: Colors.orange,
            onTap: () {
              // Navegar a la página de problemas para que los
              // administradores consulten todas las incidencias.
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
          const SizedBox(height: 6),
        ],
      ],
    );
  }

  // Se eliminó el formulario de registro de actividades porque la
  // funcionalidad se gestiona ahora fuera de esta página.

  // Se eliminó el método _clearForm porque ya no se utiliza.

  // Se eliminó el método _registerActivity porque el registro de
  // actividades se maneja fuera de esta página.

  // Se eliminó el método _buildActivitiesList porque ya no se utiliza.
}

/// Simple model class for an activity record.
// Se eliminó la clase interna _Activity porque el registro de
// actividades se maneja en otra parte de la aplicación.

/// A reusable card for metric values on the dashboard.
class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.color,
    this.onTap,
  });
  final String title;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Standardized Card styling to match ClientsPage and DashboardPage
    final cardContent = Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.white,
      margin: EdgeInsets.zero,
      child: Padding(
        // Reducir el padding para hacer más compacta la tarjeta de métricas.
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                // Reducir el tamaño de fuente para una tarjeta más pequeña.
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: cardContent,
      );
    }
    return cardContent;
  }
}

/// A reusable button for quick actions.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
        ),
        child: Text(label),
      ),
    );
  }
}
