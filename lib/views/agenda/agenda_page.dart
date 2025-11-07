import 'package:flutter/material.dart';

import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/models/material_expense.dart';
import 'package:anubis_gpt_logo/models/expenses_repository.dart';
// La clase Problem se utiliza únicamente en el repositorio de problemas y en la
// página de problemas.  Ya no se crean problemas directamente en esta página,
// por lo que se elimina la importación de Problem.
// import 'package:anubis_gpt_logo/models/problems_repository.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/gastos_viewmodel.dart';
import 'package:anubis_gpt_logo/views/jobs/job_detail_page.dart';
// Importar modelo de trabajo para usar su tipo en el calendario
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';
// Importar diálogo reutilizable para reportar problemas
import 'package:anubis_gpt_logo/widgets/dialogo_reporte_problema.dart';

/// A comprehensive agenda page that combines a dashboard overview
/// with a calendar, today’s jobs, quick actions and a form for
/// registering activities.  Activities saved via the form are
/// displayed in a list below the form.  This page is stateful to
/// maintain form data and the list of registered activities.
class AgendaPage extends StatefulWidget {
  const AgendaPage({
    super.key,
    required this.userName,
    required this.role,
  });
  final String userName;
  final String role;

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

  /// Devuelve un color asociado al identificador del trabajo.  Si
  /// aún no se ha asignado, se elige el siguiente color de una
  /// lista predefinida de tonos y se guarda en [_jobColors].
  Color _colorForJob(String jobId) {
    const palette = [
      Colors.blue,
      Colors.green,
      Colors.purple,
      Colors.orange,
      Colors.teal,
      Colors.red,
      Colors.indigo,
      Colors.pink,
    ];
    if (_jobColors.containsKey(jobId)) {
      return _jobColors[jobId]!;
    }
    final color = palette[_jobColors.length % palette.length];
    _jobColors[jobId] = color;
    return color;
  }

  // Variables de formularios y estados heredadas para mantener
  // compatibilidad con funciones existentes aunque ya no se usen
  // activamente en la nueva versión de la página.  Se conservan
  // para evitar errores de compilación en los métodos que aún
  // hacen referencia a ellas.
  String? _selectedJob;
  String _selectedStatus = 'En Progreso';
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  final TextEditingController _breakController = TextEditingController(text: '30');
  final TextEditingController _notesController = TextEditingController();
  final List<_Activity> _activities = [];
  final List<String> _employeeNames = ['Empleado 1', 'Empleado 2', 'Empleado 3'];

  @override
  void initState() {
    super.initState();
    // Cargar problemas pendientes al iniciar la página.  Se usa un
    // callback post‑frame para acceder al contexto de Provider.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProblemasViewModel>().cargarProblemas();
      // También cargar trabajos para mostrar los de hoy y permitir
      // seleccionar en el formulario de actividades.
      context.read<TrabajosViewModel>().cargarTrabajos();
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

  /// Displays a dialog to assign a new task on a selected date.  Admins can
  /// define the task name, description, assigned employee and time range.
  void _showAssignTaskDialog(DateTime date) {
    final taskNameController = TextEditingController();
    final descriptionController = TextEditingController();
    String? selectedEmployee;
    TimeOfDay? startTime;
    TimeOfDay? endTime;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              title: Text('Asignar tarea - ${date.day}/${date.month}/${date.year}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: taskNameController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre de la tarea',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Descripción (opcional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Asignar empleado',
                        border: OutlineInputBorder(),
                      ),
                      initialValue: selectedEmployee,
                      items: _employeeNames
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (value) {
                        setStateModal(() => selectedEmployee = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: startTime ?? TimeOfDay.now(),
                        );
                        if (picked != null) {
                          setStateModal(() => startTime = picked);
                        }
                      },
                      child: AbsorbPointer(
                        child: TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Hora de inicio',
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.access_time),
                          ),
                          controller: TextEditingController(
                            text: startTime == null
                                ? ''
                                : '${startTime!.hour.toString().padLeft(2, '0')}:${startTime!.minute.toString().padLeft(2, '0')}',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: endTime ?? (startTime ?? TimeOfDay.now()),
                        );
                        if (picked != null) {
                          setStateModal(() => endTime = picked);
                        }
                      },
                      child: AbsorbPointer(
                        child: TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Hora de fin',
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.access_time),
                          ),
                          controller: TextEditingController(
                            text: endTime == null
                                ? ''
                                : '${endTime!.hour.toString().padLeft(2, '0')}:${endTime!.minute.toString().padLeft(2, '0')}',
                          ),
                        ),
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
                    final taskName = taskNameController.text.trim();
                    // description is optional; selectedEmployee, startTime and endTime are required
                    if (taskName.isNotEmpty &&
                        selectedEmployee != null &&
                        startTime != null &&
                        endTime != null) {
                      // In a real app you would persist the task data.
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Tarea asignada: $taskName')),
                      );
                    }
                  },
                  child: const Text('Asignar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Shows a dialog allowing a technician to register a material expense.
  /// The user can select a type of expense and enter a description.
  /// On confirmation, the expense is added to the pending list in the
  /// [ExpensesRepository].
  void _showRegisterMaterialExpenseDialog() {
    String selectedType = 'Materiales';
    final descriptionController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              title: const Text('Registrar gasto de materiales'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Dropdown for expense type.  In a real app this
                    // list should come from Firestore (tipos de gastos).
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de gasto',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'Materiales', child: Text('Materiales')),
                        DropdownMenuItem(
                            value: 'Combustible', child: Text('Combustible')),
                        DropdownMenuItem(
                            value: 'Salarios', child: Text('Salarios')),
                        DropdownMenuItem(
                            value: 'Oficina', child: Text('Oficina')),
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
                      decoration: const InputDecoration(
                        labelText: 'Descripción del gasto',
                        border: OutlineInputBorder(),
                      ),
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
                    final desc = descriptionController.text.trim();
                    if (desc.isNotEmpty) {
                      // Create a pending expense without amount.
                      ExpensesRepository.addPending(MaterialExpense(
                        type: selectedType,
                        description: desc,
                      ));
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'Gasto registrado y pendiente de aprobación.')),
                      );
                    }
                  },
                  child: const Text('Registrar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Determine the appropriate action label for a job card based on
  /// the current user's role and the status of the job.  Admin and
  /// finance roles always see "Ver Detalles" since they do not perform
  /// operational tasks themselves.  Technicians see context‑specific
  /// actions: register an activity for active jobs or start a job
  /// that is pending.  Any other status falls back to "Ver Detalles".
  String _buttonLabelForStatus(String status) {
    // Supervisory roles only need to view details.
    if (widget.role == 'PERF_ADMIN' || widget.role == 'PERF_FIN') {
      return 'Ver Detalles';
    }
    // Technician role: choose label based on status.
    switch (status) {
      case 'Activo':
        return 'Registrar Actividad';
      case 'Pendiente':
        return 'Iniciar Trabajo';
      default:
        // For "Programado" and any other statuses, default to view details.
        return 'Ver Detalles';
    }
  }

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
        backgroundColor: Colors.grey[100],
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(context),
              const SizedBox(height: 16),
              Text(
                'Mi Agenda de Trabajo',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Gestiona tus trabajos asignados y registra actividades diarias',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Colors.grey[700]),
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
              _buildTasksForSelectedDate(context),
              const SizedBox(height: 16),
              // El botón de problemas se ha movido al icono de
              // notificaciones en la barra superior.
            ],
          ),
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
          return 'Administrador';
        case 'PERF_FIN':
          return 'Finanzas';
        case 'PERF_TEC':
          return 'Técnico';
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
            backgroundColor: Colors.blue,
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
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              roleLabel(),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        const Spacer(),
        // Icono de notificaciones que muestra el listado de problemas.
        IconButton(
          icon: const Icon(Icons.notifications),
          tooltip: 'Problemas',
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

  /// Muestra una lista de trabajos para la fecha seleccionada.  Si no
  /// se ha seleccionado ninguna fecha, devuelve un contenedor vacío.
  Widget _buildTasksForSelectedDate(BuildContext context) {
    if (_selectedDate == null) {
      return const SizedBox.shrink();
    }
    final trabajos = context.watch<TrabajosViewModel>().trabajos;
    final selected = DateTime(
        _selectedDate!.year, _selectedDate!.month, _selectedDate!.day);
    final jobsForDate = trabajos.where((t) {
      final start = DateTime(
          t.fechaInicio.year, t.fechaInicio.month, t.fechaInicio.day);
      final end = DateTime(
          t.fechaFin.year, t.fechaFin.month, t.fechaFin.day);
      final fallsOnDate =
          selected.compareTo(start) >= 0 && selected.compareTo(end) <= 0;
      // Filtrar por técnico: mostrar sólo los trabajos asignados al
      // usuario actual cuando el rol es técnico.  Para otros roles
      // mostrar todos los trabajos.
      if (widget.role == 'PERF_TEC') {
        return fallsOnDate &&
            t.empleadosAsignados.contains(widget.userName);
      } else {
        return fallsOnDate;
      }
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Trabajos para ${selected.day}/${selected.month}/${selected.year}',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (jobsForDate.isEmpty)
          const Text('No hay trabajos para esta fecha.'),
        for (final job in jobsForDate)
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const Icon(Icons.work_outline),
              title: Text(job.titulo),
              // Mostrar cliente(s) y rango de horas en la fecha seleccionada.
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Mostrar clientes asignados (si hay varios) o el cliente principal.
                  Text(
                    job.clientesAsignados.isNotEmpty
                    ? 'Clientes: ${job.clientesAsignados.join(', ')}'
                        : 'Cliente: ${job.cliente}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.black54),
                  ),
                  // Mostrar horario de la actividad en la fecha seleccionada.
                  Text(
                    'Hora: '
                    '${job.fechaInicio.hour.toString().padLeft(2, '0')}:${job.fechaInicio.minute.toString().padLeft(2, '0')} - '
                    '${job.fechaFin.hour.toString().padLeft(2, '0')}:${job.fechaFin.minute.toString().padLeft(2, '0')}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.black54),
                  ),
                  // Mostrar técnicos asignados cuando existan.
                  if (job.empleadosAsignados.isNotEmpty)
                    Text(
                      'Técnicos: ${job.empleadosAsignados.join(', ')}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: Colors.black54),
                    ),
                ],
              ),
              trailing: Chip(
                label: Text(job.estado),
                backgroundColor: _statusColor(job.estado),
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
            ),
          ),
      ],
    );
  }

  // Nota: En esta versión el historial y el reporte de problemas están
  // disponibles desde el icono de notificaciones en la barra superior.
  // Se ha eliminado el botón y el método específicos que estaban aquí
  // (_buildProblemHistoryButton y _showMyProblemsDialog) para evitar
  // duplicar funcionalidad.

  /// Devuelve un color para el estado de un trabajo.  Se extrae de la
  /// función privada de la clase original para reutilizar en la
  /// sección de trabajos por fecha.
  Color _statusColor(String status) {
    switch (status) {
      case 'En Progreso':
        return Colors.orange;
      case 'Completo':
        return Colors.green;
      case 'Pendiente':
        return Colors.blue;
      case 'Cancelado':
        return Colors.red;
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
    final trabajosVM = context.read<TrabajosViewModel>();
    final allJobs = trabajosVM.trabajos;
    final relevantJobs = widget.role == 'PERF_TEC'
        ? allJobs
            .where((t) => t.empleadosAsignados.contains(widget.userName))
            .toList()
        : allJobs;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        Widget content;
        String title;
        if (metric == 'Trabajos Hoy') {
          final today = DateTime.now();
          final jobsToday = relevantJobs.where((t) =>
              t.fechaInicio.year == today.year &&
              t.fechaInicio.month == today.month &&
              t.fechaInicio.day == today.day).toList();
          title = 'Trabajos de Hoy';
          content = jobsToday.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No hay trabajos para hoy.'),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: jobsToday.length,
                  itemBuilder: (context, index) {
                    final job = jobsToday[index];
                    return ListTile(
                      leading: const Icon(Icons.work_outline),
                      title: Text(job.titulo),
                      subtitle: Text(
                          '${job.clientesAsignados.isNotEmpty ? job.clientesAsignados.join(', ') : job.cliente} • '
                          '${job.fechaInicio.hour.toString().padLeft(2, '0')}:${job.fechaInicio.minute.toString().padLeft(2, '0')} - '
                          '${job.fechaFin.hour.toString().padLeft(2, '0')}:${job.fechaFin.minute.toString().padLeft(2, '0')}'),
                      trailing: Chip(
                        label: Text(job.estado),
                        backgroundColor: _statusColor(job.estado),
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
                );
        } else if (metric == 'Horas Registradas') {
          // Construir un mapa de horas por técnico.
          final Map<String, double> horasPorTecnico = {};
          trabajosVM.actividadesPorTrabajo.forEach((jobId, acts) {
            for (final a in acts) {
              if (widget.role == 'PERF_TEC' &&
                  a.empleadoId != widget.userName) {
                continue;
              }
              horasPorTecnico.update(a.empleadoId, (value) => value + a.horasTrabajadas,
                  ifAbsent: () => a.horasTrabajadas);
            }
          });
          title = 'Horas registradas';
          content = horasPorTecnico.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No se han registrado horas.'),
                )
              : ListView(
                  shrinkWrap: true,
                  children: horasPorTecnico.entries.map((entry) {
                    final hours = entry.value;
                    final label = entry.key;
                    final hoursStr = hours == hours.roundToDouble()
                        ? hours.toStringAsFixed(0)
                        : hours.toStringAsFixed(1);
                    return ListTile(
                      leading: const Icon(Icons.access_time),
                      title: Text('Técnico: $label'),
                      subtitle: Text('Horas: $hoursStr'),
                    );
                  }).toList(),
                );
        } else if (metric == 'Trabajos Completados') {
          final completed = relevantJobs
              .where((t) => t.estado.toLowerCase() == 'completo')
              .toList();
          title = 'Trabajos completados';
          content = completed.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No hay trabajos completados.'),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: completed.length,
                  itemBuilder: (context, index) {
                    final job = completed[index];
                    return ListTile(
                      leading: const Icon(Icons.check_circle_outline),
                      title: Text(job.titulo),
                      subtitle: Text(job.rangoFechas),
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
                );
        } else {
          // Pendientes
          final pending = relevantJobs
              .where((t) => t.estado.toLowerCase() == 'pendiente')
              .toList();
          title = 'Trabajos pendientes';
          content = pending.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No hay trabajos pendientes.'),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: pending.length,
                  itemBuilder: (context, index) {
                    final job = pending[index];
                    return ListTile(
                      leading: const Icon(Icons.pending_actions),
                      title: Text(job.titulo),
                      subtitle: Text(job.rangoFechas),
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
                );
        }
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Flexible(child: content),
            ],
          ),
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
    // Calcular métricas dinámicas a partir de los datos de trabajos y
    // actividades.  Se filtran por rol para mostrar sólo los
    // trabajos asignados al usuario cuando corresponde.
    final trabajosVM = context.watch<TrabajosViewModel>();
    final allJobs = trabajosVM.trabajos;
    // Filtrar trabajos para técnicos
    final relevantJobs = widget.role == 'PERF_TEC'
        ? allJobs
            .where((t) => t.empleadosAsignados.contains(widget.userName))
            .toList()
        : allJobs;
    final today = DateTime.now();
    final jobsToday = relevantJobs.where((t) {
      return t.fechaInicio.year == today.year &&
          t.fechaInicio.month == today.month &&
          t.fechaInicio.day == today.day;
    }).toList();
    final completedJobs = relevantJobs
        .where((t) => t.estado.toLowerCase() == 'completo')
        .toList();
    final pendingJobs = relevantJobs
        .where((t) => t.estado.toLowerCase() == 'pendiente')
        .toList();
    // Calcular horas registradas a partir de actividades.  Se suma
    // sólo para actividades del usuario cuando es técnico; para
    // administradores se suman todas las horas.
    double totalHoras = 0.0;
    final activitiesMap = trabajosVM.actividadesPorTrabajo;
    activitiesMap.forEach((jobId, acts) {
      for (final a in acts) {
        // filtrar por técnico si corresponde
        if (widget.role == 'PERF_TEC') {
          if (a.empleadoId == widget.userName) {
            totalHoras += a.horasTrabajadas;
          }
        } else {
          totalHoras += a.horasTrabajadas;
        }
      }
    });
    String horasStr;
    // Redondear a una décima si tiene decimales; sino mostrar sin
    // decimales.
    if (totalHoras == totalHoras.roundToDouble()) {
      horasStr = totalHoras.toStringAsFixed(0);
    } else {
      horasStr = totalHoras.toStringAsFixed(1);
    }
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _MetricCard(
          title: 'Trabajos Hoy',
          value: '${jobsToday.length}',
          color: Colors.blue,
          onTap: () => _showMetricDetails('Trabajos Hoy'),
        ),
        _MetricCard(
          title: 'Horas Registradas',
          value: horasStr,
          color: Colors.green,
          onTap: () => _showMetricDetails('Horas Registradas'),
        ),
        _MetricCard(
          title: 'Trabajos Completados',
          value: '${completedJobs.length}',
          color: Colors.purple,
          onTap: () => _showMetricDetails('Trabajos Completados'),
        ),
        _MetricCard(
          title: 'Pendientes',
          value: '${pendingJobs.length}',
          color: Colors.orange,
          onTap: () => _showMetricDetails('Pendientes'),
        ),
      ],
    );
  }

  /// Calendar heading and a basic placeholder grid for dates.
  Widget _buildCalendarSection(BuildContext context) {
    // Lista de nombres de los meses en español.
    const monthNames = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    final TextStyle? headingStyle = Theme.of(context)
        .textTheme
        .titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);
    final monthLabel =
        '${monthNames[_currentMonth.month - 1]} ${_currentMonth.year}';

    // Calcular los días del mes y las celdas necesarias para construir
    // el calendario.  Cada fila tiene siete columnas (lunes‑domingo).
    final firstDayOfMonth = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(
        _currentMonth.year, _currentMonth.month);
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
      final bool isSelected = _selectedDate != null &&
          date != null &&
          date.year == _selectedDate!.year &&
          date.month == _selectedDate!.month &&
          date.day == _selectedDate!.day;
      // Obtener lista de trabajos que abarcan esta fecha para
      // colorear la celda con franjas.  Se calcula un rango de
      // fechas por trabajo y se comprueba si la fecha pertenece.
      final List<Trabajo> jobsOnDate = [];
      if (date != null) {
        final trabajos = context.watch<TrabajosViewModel>().trabajos;
        final d = DateTime(date.year, date.month, date.day);
        for (final t in trabajos) {
          final start = DateTime(t.fechaInicio.year, t.fechaInicio.month, t.fechaInicio.day);
          final end = DateTime(t.fechaFin.year, t.fechaFin.month, t.fechaFin.day);
          if (d.compareTo(start) >= 0 && d.compareTo(end) <= 0) {
            jobsOnDate.add(t);
          }
        }
      }
      // Seleccionar hasta cuatro trabajos para pintar franjas; si hay más
      // se omiten los adicionales.
      final stripes = jobsOnDate.length > 4 ? jobsOnDate.sublist(0, 4) : jobsOnDate;
      return GestureDetector(
        onTap: date == null
            ? null
            : () {
                setState(() {
                  _selectedDate = date;
                });
              },
        child: Container(
          height: 40,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: isSelected ? Border.all(color: Colors.blue, width: 2) : null,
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
                              color: _colorForJob(stripes[i].id)
                                  .withAlpha(isSelected ? 128 : 77),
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
                      // Al cambiar de mes se elimina la selección de fecha.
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
          children: const [
            Expanded(child: Center(child: Text('Lun'))),
            Expanded(child: Center(child: Text('Mar'))),
            Expanded(child: Center(child: Text('Mié'))),
            Expanded(child: Center(child: Text('Jue'))),
            Expanded(child: Center(child: Text('Vie'))),
            Expanded(child: Center(child: Text('Sáb'))),
            Expanded(child: Center(child: Text('Dom'))),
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
                children: [
                  for (int j = 0; j < 7; j++) buildCell(cells[i + j]),
                ],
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
    // Genera una fila vacía con tantas celdas como elementos tenga la lista.
    return TableRow(
      children: [for (var _ in cells) const SizedBox.shrink()],
    );
  }

  /// Section listing today’s jobs with status badges and actions.
  // ignore: unused_element
  Widget _buildTodayJobsSection(BuildContext context) {
    final TextStyle? sectionTitleStyle = Theme.of(context)
        .textTheme
        .titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);
    // Obtener trabajos del view model y filtrar los que inician hoy.
    final trabajos = context.watch<TrabajosViewModel>().trabajos;
    final hoy = DateTime.now();
    final trabajosHoy = trabajos.where((t) {
      return t.fechaInicio.year == hoy.year &&
          t.fechaInicio.month == hoy.month &&
          t.fechaInicio.day == hoy.day;
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Trabajos de Hoy', style: sectionTitleStyle),
        Text(
          // Mostrar la fecha de hoy en formato simple
          '${hoy.day}/${hoy.month}/${hoy.year}',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: Colors.grey[600]),
        ),
        const SizedBox(height: 8),
        if (trabajosHoy.isEmpty)
          const Text('No hay trabajos asignados para hoy.')
        else
          for (int i = 0; i < trabajosHoy.length; i++) ...[
            _JobCard(
              title: trabajosHoy[i].titulo,
              subtitle: trabajosHoy[i].cliente,
              timeRange:
                  '${trabajosHoy[i].fechaInicio.hour.toString().padLeft(2, '0')}:${trabajosHoy[i].fechaInicio.minute.toString().padLeft(2, '0')} - '
                  '${trabajosHoy[i].fechaFin.hour.toString().padLeft(2, '0')}:${trabajosHoy[i].fechaFin.minute.toString().padLeft(2, '0')}',
              status: trabajosHoy[i].estado,
              statusColor: trabajosHoy[i].estado == 'Pendiente'
                  ? Colors.orange
                  : trabajosHoy[i].estado == 'En Progreso'
                      ? Colors.blue
                      : trabajosHoy[i].estado == 'Completo'
                          ? Colors.green
                          : Colors.grey,
              buttonLabel: _buttonLabelForStatus(trabajosHoy[i].estado),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  /// Section of quick action buttons.
  // ignore: unused_element
  Widget _buildQuickActionsSection(BuildContext context) {
    final TextStyle? sectionTitleStyle = Theme.of(context)
        .textTheme
        .titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Acciones Rápidas', style: sectionTitleStyle),
        const SizedBox(height: 8),
        // Removed "Registrar Llegada" action (admins/technicians no longer track arrivals).
        _ActionButton(
          label: 'Reportar Problema',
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
            label: 'Registrar Materiales',
            color: Colors.purple,
            onTap: _showRegisterMaterialExpenseDialog,
          ),
          const SizedBox(height: 6),
        ] else ...[
          _ActionButton(
            label: 'Solicitar Materiales',
            color: Colors.purple,
            onTap: () {},
          ),
          const SizedBox(height: 6),
        ],
        // Removed "Ver Historial" action.
        // Only administrators can view the list of reported problems.
        if (widget.role == 'PERF_ADMIN') ...[
          _ActionButton(
            label: 'Ver Problemas',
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

  /// Form to register a new activity.  When the user taps the
  /// “Registrar Actividad” button, a new entry is added to the
  /// [_activities] list and the form is cleared.
  // ignore: unused_element
  Widget _buildRegisterActivityForm(BuildContext context) {
    final TextStyle? sectionTitleStyle = Theme.of(context)
        .textTheme
        .titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Registrar Actividad de Trabajo', style: sectionTitleStyle),
        Text(
          'Documenta las horas trabajadas y observaciones',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: Colors.grey[600]),
        ),
        const SizedBox(height: 12),
        // Trabajo asignado
        Builder(builder: (context) {
          // Obtenemos la lista de trabajos del view model y filtramos títulos
          // duplicados para evitar que aparezcan varias opciones con el
          // mismo valor.  Se utiliza un conjunto para llevar el control
          // de valores únicos manteniendo el orden de inserción.
          final trabajos = context.watch<TrabajosViewModel>().trabajos;
          final seen = <String>{};
          final items = trabajos
              .where((t) => seen.add(t.titulo))
              .map((t) => DropdownMenuItem<String>(
                    value: t.titulo,
                    child: Text(t.titulo),
                  ))
              .toList();
          // Determinar el valor actual.  Si el valor almacenado no está
          // presente en las opciones actuales se selecciona el primero
          // disponible, o se deja como null si no hay opciones.
          final currentValue = items.any((item) => item.value == _selectedJob)
              ? _selectedJob
              : (items.isNotEmpty ? items.first.value : null);
          // Actualizar el estado si el valor actual es distinto al
          // almacenado.  Esto garantiza coherencia cuando se cambian
          // dinámicamente los trabajos (por ejemplo, al borrar uno).
          if (currentValue != _selectedJob) {
            // No llamar a setState dentro del build cuando estamos en
            // una fase de construcción; programar un microtask para
            // actualizar después del build.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                setState(() {
                  _selectedJob = currentValue;
                });
              }
            });
          }
          return DropdownButtonFormField<String>(
            initialValue: currentValue,
            decoration: const InputDecoration(
              labelText: 'Trabajo Asignado',
              border: OutlineInputBorder(),
            ),
            items: items,
            onChanged: (value) {
              setState(() => _selectedJob = value);
            },
          );
        }),
        const SizedBox(height: 12),
        // Fecha
        GestureDetector(
          onTap: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: _selectedDate ?? now,
              firstDate: DateTime(now.year - 1),
              lastDate: DateTime(now.year + 1),
            );
            if (picked != null) {
              setState(() => _selectedDate = picked);
            }
          },
          child: AbsorbPointer(
            child: TextFormField(
              decoration: InputDecoration(
                labelText: 'Fecha',
                border: const OutlineInputBorder(),
                suffixIcon: const Icon(Icons.calendar_today),
              ),
              controller: TextEditingController(
                text: _selectedDate != null
                    ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                    : '',
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Estado
        DropdownButtonFormField<String>(
          initialValue: _selectedStatus,
          decoration: const InputDecoration(
            labelText: 'Estado del Trabajo',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'En Progreso', child: Text('En Progreso')),
            DropdownMenuItem(value: 'Completo', child: Text('Completo')),
            DropdownMenuItem(value: 'Pendiente', child: Text('Pendiente')),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedStatus = value);
            }
          },
        ),
        const SizedBox(height: 12),
        // Hora inicio
        GestureDetector(
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: _startTime ?? TimeOfDay.now(),
            );
            if (picked != null) {
              setState(() => _startTime = picked);
            }
          },
          child: AbsorbPointer(
            child: TextFormField(
              decoration: const InputDecoration(
                labelText: 'Hora de Inicio',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.access_time),
              ),
              controller: TextEditingController(
                text: _startTime != null ? _startTime!.format(context) : '',
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Hora fin
        GestureDetector(
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: _endTime ?? TimeOfDay.now(),
            );
            if (picked != null) {
              setState(() => _endTime = picked);
            }
          },
          child: AbsorbPointer(
            child: TextFormField(
              decoration: const InputDecoration(
                labelText: 'Hora de Fin',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.access_time),
              ),
              controller: TextEditingController(
                text: _endTime != null ? _endTime!.format(context) : '',
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Descanso
        TextFormField(
          controller: _breakController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Tiempo de Descanso (min)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        // Notas
        TextFormField(
          controller: _notesController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Notas y Observaciones',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _clearForm,
                child: const Text('Limpiar Formulario'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: _registerActivity,
                child: const Text('Registrar Actividad'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Clears the form fields without saving.
  void _clearForm() {
    setState(() {
      // Al limpiar el formulario se deja el trabajo sin seleccionar
      // para que el usuario elija uno de la lista actual.  No se
      // asigna un valor por defecto para evitar errores cuando el
      // valor ya no existe en la lista de trabajos.
      _selectedJob = null;
      _selectedDate = null;
      _selectedStatus = 'En Progreso';
      _startTime = null;
      _endTime = null;
      _breakController.text = '30';
      _notesController.clear();
    });
  }

  /// Saves the current form as an activity and resets the form.
  void _registerActivity() {
    // Validación: asegurar que se haya seleccionado un trabajo, una fecha y horas.
    if (_selectedJob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes seleccionar un trabajo')), 
      );
      return;
    }
    if (_selectedDate == null || _startTime == null || _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Completa la fecha y las horas para continuar')), 
      );
      return;
    }
    final activity = _Activity(
      job: _selectedJob!,
      date: _selectedDate!,
      status: _selectedStatus,
      startTime: _startTime!,
      endTime: _endTime!,
      breakMinutes: int.tryParse(_breakController.text) ?? 0,
      notes: _notesController.text,
    );
    setState(() {
      _activities.add(activity);
      _clearForm();
    });
  }

  /// Builds a list of registered activities.
  // ignore: unused_element
  Widget _buildActivitiesList(BuildContext context) {
    final TextStyle? titleStyle = Theme.of(context)
        .textTheme
        .titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Actividades', style: titleStyle),
        const SizedBox(height: 8),
        for (final act in _activities)
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    act.job,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Fecha: ${act.date.day}/${act.date.month}/${act.date.year}',
                  ),
                  Text(
                    'Estado: ${act.status}',
                  ),
                  Text(
                    'Horario: ${act.startTime.format(context)} - ${act.endTime.format(context)}',
                  ),
                  Text(
                    'Descanso: ${act.breakMinutes} min',
                  ),
                  if (act.notes.isNotEmpty)
                    Text('Notas: ${act.notes}'),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Simple model class for an activity record.
class _Activity {
  final String job;
  final DateTime date;
  final String status;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final int breakMinutes;
  final String notes;

  _Activity({
    required this.job,
    required this.date,
    required this.status,
    required this.startTime,
    required this.endTime,
    required this.breakMinutes,
    required this.notes,
  });
}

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
    final cardContent = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.05),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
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

/// A card representing a single job entry.
class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.title,
    required this.subtitle,
    required this.timeRange,
    required this.status,
    required this.statusColor,
    required this.buttonLabel,
  });

  final String title;
  final String subtitle;
  final String timeRange;
  final String status;
  final Color statusColor;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          const BoxShadow(
            // Use RGBO for semi‑transparent black shadow
            color: Color.fromRGBO(0, 0, 0, 0.05),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  // Aplica una opacidad del 15 % al color de estado sin
                  // utilizar las propiedades de canal (red, green, blue), ya
                  // que están en desuso.
                  color: statusColor.withAlpha((255 * 0.15).round()),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status,
                  style: TextStyle(color: statusColor, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.schedule, size: 16, color: Colors.grey),
              const SizedBox(width: 4),
              Text(timeRange, style: const TextStyle(color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: statusColor,
                foregroundColor: Colors.white,
              ),
              child: Text(buttonLabel),
            ),
          ),
        ],
      ),
    );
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