import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/problem.dart';
import '../../presentation/viewmodels/problemas_viewmodel.dart';
import '../../presentation/viewmodels/trabajos_viewmodel.dart';
import '../../presentation/viewmodels/gastos_viewmodel.dart';
import '../../widgets/dialogo_reporte_problema.dart';
import '../../models/job.dart';
import '../../models/gasto.dart';
import '../../models/trabajo_asignado.dart';
import '../../presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';
import '../../presentation/providers/user_session_provider.dart';
import '../../presentation/viewmodels/usuarios_viewmodel.dart';
import '../../models/usuario.dart';

/// Página para visualizar y reportar problemas.
///
/// Esta implementación permite filtrar los problemas por texto,
/// tipo de referencia y estado (pendiente, resuelto o ignorado).
/// Al pulsar sobre un problema se abre un diálogo que muestra
/// detalladamente la información del problema seleccionado.
class ProblemsPage extends StatefulWidget {
  const ProblemsPage({super.key, required this.userName, required this.role});

  /// Nombre de usuario actual.  Se utiliza para filtrar los
  /// problemas según quién los reportó, excepto para los
  /// administradores que ven todos los problemas.
  final String userName;

  /// Rol del usuario actual.  Los administradores pueden ver
  /// todos los problemas, mientras que técnicos y finanzas sólo
  /// ven aquellos reportados por ellos mismos.
  final String role;

  @override
  State<ProblemsPage> createState() => _ProblemsPageState();
}

/// Estado asociado a [ProblemsPage].  Gestiona los filtros y la
/// interacción con la lista de problemas, así como la apertura
/// de diálogos para mostrar detalles.
class _ProblemsPageState extends State<ProblemsPage> {
  // Controladores de búsqueda independientes
  final TextEditingController _pendingSearchController =
      TextEditingController();
  final TextEditingController _historySearchController =
      TextEditingController();

  // Filtro de trabajo seleccionado
  String? _selectedJobId;

  // Roles seleccionados independientes
  String _pendingSelectedRole = 'Todos';
  String _historySelectedRole = 'Todos';

  @override
  void initState() {
    super.initState();
    // Listeners para actualizar la UI al escribir
    _pendingSearchController.addListener(() => setState(() {}));
    _historySearchController.addListener(() => setState(() {}));

    // Cargar datos necesarios para los filtros
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final empresaId = context.read<UserSessionProvider>().empresaId;
      context.read<TrabajosAsignadosViewModel>().cargarTrabajosAsignados();
      context.read<ProblemasViewModel>().cargarProblemas(empresaId);
      context.read<UsuariosViewModel>().cargarUsuarios();
    });
  }

  @override
  void dispose() {
    _pendingSearchController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  /// Aplica filtros a una lista de problemas
  List<Problema> _applyFilters(
    List<Problema> problems,
    String query,
    String role,
    String? assignmentId,
  ) {
    var list = problems;
    final q = query.trim().toLowerCase();

    // Filtrar por texto
    if (q.isNotEmpty) {
      list = list
          .where(
            (p) =>
                p.title.toLowerCase().contains(q) ||
                p.details.toLowerCase().contains(q),
          )
          .toList();
    }

    // Filtrar por rol (ahora el valor es "Rol - Nombre")
    if (role != 'Todos') {
      // El formato es "Rol - Nombre", así que comparamos con esa combinación
      list = list
          .where((p) => '${p.reporterRole} - ${p.reporterName}' == role)
          .toList();
    }

    // Filtrar por asignación de trabajo específica
    if (assignmentId != null && assignmentId.isNotEmpty) {
      list = list.where((p) => p.trabajoAsignadoId == assignmentId).toList();
    }

    return list;
  }

  /// Verifica si el usuario actual es técnico asignado al trabajo
  bool _esTecnicoAsignado(Problema problem) {
    if (widget.role != 'PERF_TEC') return false;

    final trabajosAsignadosVM = context.read<TrabajosAsignadosViewModel>();
    final userId = context.read<UserSessionProvider>().userId;

    // Obtener mis asignaciones
    final myAssignments = trabajosAsignadosVM.trabajos
        .where((t) => t.tecnicosAsignados.contains(userId))
        .toList();

    // Caso A: Vinculado a una asignación específica
    if (problem.trabajoAsignadoId.isNotEmpty) {
      if (myAssignments.any((a) => a.id == problem.trabajoAsignadoId)) {
        return true;
      }
    }

    // Caso B: Vinculado a un trabajo genérico
    if (problem.trabajoId.isNotEmpty) {
      if (myAssignments.any((a) => a.trabajoId == problem.trabajoId)) {
        return true;
      }
    }

    // Caso C: Referencia
    if (problem.referenciaTipo == 'Trabajo' && problem.referenciaId != null) {
      if (myAssignments.any((a) => a.id == problem.referenciaId)) return true;
      if (myAssignments.any((a) => a.trabajoId == problem.referenciaId))
        return true;
    }

    return false;
  }

  /// Confirmar y marcar como resuelto
  Future<void> _confirmarResolver(
    BuildContext context,
    Problema problem,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar'),
        content: const Text('¿Marcar este problema como resuelto?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      Navigator.of(context).pop(); // Cerrar diálogo de detalles
      final problemasVM = context.read<ProblemasViewModel>();
      final empresaId = context.read<UserSessionProvider>().empresaId;
      final userId = context.read<UserSessionProvider>().userId;
      await problemasVM.resolver(problem.id, empresaId, userId, widget.role);
    }
  }

  void _editProblem(BuildContext context, Problema problem) {
    Navigator.of(context).pop(); // Cerrar diálogo de detalles
    final empresaId = context.read<UserSessionProvider>().empresaId;
    final trabajosVM = context.read<TrabajosViewModel>();
    final gastosVM = context.read<GastosViewModel>();
    final trabajosAsignadosVM = context.read<TrabajosAsignadosViewModel>();
    final problemasVM = context.read<ProblemasViewModel>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      isDismissible: false,
      builder: (_) => DialogoReporteProblema(
        userName: widget.userName,
        role: widget.role,
        jobs: trabajosVM.trabajos,
        gastos: gastosVM.gastos,
        trabajosAsignados: trabajosAsignadosVM.trabajos,
        problema: problem,
        onSave: (problemaActualizado) {
          final p = problemaActualizado.copyWith(empresaId: empresaId);
          problemasVM.actualizar(p);
        },
      ),
    );
  }

  String _getResolverName(Problema problem, UsuariosViewModel usuariosVM) {
    if (!problem.resuelto) return '';
    // Usar resueltoPorId si existe, sino fallback a actualizadoPorId (legacy)
    final idToUse = problem.resueltoPorId.isNotEmpty
        ? problem.resueltoPorId
        : problem.actualizadoPorId;

    if (idToUse.isEmpty) return '';

    try {
      final user = usuariosVM.usuarios.firstWhere((u) => u.id == idToUse);
      return user.nombre;
    } catch (_) {
      return idToUse;
    }
  }

  String _getResolverRole(Problema problem, UsuariosViewModel usuariosVM) {
    if (!problem.resuelto) return '';
    // Usar resueltoPorId si existe, sino fallback a actualizadoPorId (legacy)
    final idToUse = problem.resueltoPorId.isNotEmpty
        ? problem.resueltoPorId
        : problem.actualizadoPorId;

    if (idToUse.isEmpty) return '';

    try {
      final user = usuariosVM.usuarios.firstWhere((u) => u.id == idToUse);
      return user.perfilId;
    } catch (_) {
      return '';
    }
  }

  /// Muestra los detalles completos de un problema en un diálogo.
  void _showProblemDetails(BuildContext context, Problema problem) {
    final trabajosVM = context.read<TrabajosViewModel>();
    final gastosVM = context.read<GastosViewModel>();
    final trabajosAsignadosVM = context.read<TrabajosAsignadosViewModel>();
    final usuariosVM = context.read<UsuariosViewModel>();

    // Helper para formatear roles
    String formatRole(String role) {
      switch (role) {
        case 'PERF_ADMIN':
          return 'Administrador';
        case 'PERF_TEC':
          return 'Técnico';
        case 'PERF_FIN':
          return 'Finanzas';
        default:
          return role;
      }
    }

    // Buscar usuario reportante dinámicamente
    String reporterName = problem.reporterName;
    String reporterRole = problem.reporterRole;
    if (problem.reportadoPorId.isNotEmpty) {
      try {
        final user = usuariosVM.usuarios.firstWhere(
          (u) => u.id == problem.reportadoPorId,
        );
        reporterName = user.nombre;
        reporterRole = user.perfilId;
      } catch (_) {
        // Fallback a los datos del problema o ID si no se encuentra
        if (reporterName.isEmpty) reporterName = problem.reportadoPorId;
      }
    }

    // Construir texto de referencia según el tipo.
    String refText = 'Tipo: ${problem.referenciaTipo}';
    if (problem.referenciaTipo == 'Trabajo' && problem.referenciaId != null) {
      // Interpretar la referencia como una asignación de trabajo en lugar
      // de un trabajo genérico.
      TrabajoAsignado? asignacion;
      try {
        asignacion = trabajosAsignadosVM.trabajos.firstWhere(
          (a) => a.id == problem.referenciaId,
        );
      } catch (_) {
        asignacion = null;
      }
      if (asignacion != null) {
        String titulo = asignacion.tituloTrabajo;
        if (titulo.isEmpty) {
          try {
            final job = trabajosVM.trabajos.firstWhere(
              (j) => j.id == asignacion!.trabajoId,
            );
            titulo = job.titulo;
          } catch (_) {
            titulo = 'Trabajo ${asignacion.trabajoId}';
          }
        }
        final date = asignacion.fechaInicio;
        final dateStr = '${date.day}/${date.month}/${date.year}';
        refText = 'Trabajo asignado: $titulo - $dateStr';
      } else {
        // Fallback
        final matching = trabajosVM.trabajos
            .where((t) => t.id == problem.referenciaId)
            .toList();
        if (matching.isNotEmpty) {
          final job = matching.first;
          refText = 'Trabajo: ${job.titulo}';
        } else {
          refText = 'Trabajo id ${problem.referenciaId}';
        }
      }
    } else if (problem.referenciaTipo == 'Gasto' &&
        problem.referenciaId != null) {
      final matching = gastosVM.gastos
          .where((g) => g.id == problem.referenciaId)
          .toList();
      if (matching.isNotEmpty) {
        final gasto = matching.first;
        refText = 'Gasto: \$${gasto.monto.toStringAsFixed(2)}';
      } else {
        refText = 'Gasto id ${problem.referenciaId}';
      }
    }

    showDialog(
      context: context,
      builder: (context) {
        // Verificar permisos
        final puedeModificar =
            widget.role == 'PERF_ADMIN' || _esTecnicoAsignado(problem);

        return AlertDialog(
          title: Text(problem.title),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(problem.details),
                const SizedBox(height: 8),
                if (problem.referenciaTipo != 'Otro')
                  Text(
                    refText, // Ya incluye "Trabajo asignado: ..."
                    style: const TextStyle(fontSize: 12),
                  ),
                if (problem.address != null && problem.address!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Dirección: ${problem.address!}',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ),
                if (problem.imagePath != null && problem.imagePath!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Imagen: ${problem.imagePath!}',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Reportado por: $reporterName (${formatRole(reporterRole)})',
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (problem.resuelto)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Builder(
                      builder: (context) {
                        final rName = _getResolverName(problem, usuariosVM);
                        final rRole = _getResolverRole(problem, usuariosVM);
                        final rRoleStr = rRole.isNotEmpty
                            ? ' (${formatRole(rRole)})'
                            : '';
                        return Text(
                          'Resuelto por: $rName$rRoleStr',
                          style: const TextStyle(
                            fontStyle: FontStyle.italic,
                            fontSize: 12,
                            color: Colors.green,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            if (puedeModificar && !problem.resuelto) ...[
              TextButton.icon(
                icon: const Icon(Icons.check_circle),
                label: const Text('Marcar como Resuelto'),
                onPressed: () => _confirmarResolver(context, problem),
              ),
            ],
            if (widget.role == 'PERF_ADMIN') ...[
              TextButton.icon(
                icon: const Icon(Icons.edit),
                label: const Text('Editar'),
                onPressed: () => _editProblem(context, problem),
              ),
            ],

            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppLocalizations.of(context)!.closeButton),
            ),
          ],
        );
      },
    );
  }

  /// Construye el contenido de una pestaña con sus propios filtros y lista
  Widget _buildTabContent({
    required List<Problema> problems,
    required TextEditingController searchController,
    required String selectedRole,
    required List<String> roleOptions,
    required Function(String?) onRoleChanged,
    required String emptyMessage,
    required List<TrabajoAsignado> myAssignments,
  }) {
    final trabajosVM = context.read<TrabajosViewModel>();
    final gastosVM = context.read<GastosViewModel>();
    final trabajosAsignadosVM = context.read<TrabajosAsignadosViewModel>();

    // Helper para formatear roles en el filtro
    String formatRoleOption(String roleOption) {
      if (roleOption == 'Todos') return 'Todos';
      final parts = roleOption.split(' - ');
      if (parts.length == 2) {
        String roleCode = parts[0];
        String name = parts[1];
        String readableRole;
        switch (roleCode) {
          case 'PERF_ADMIN':
            readableRole = 'Administrador';
            break;
          case 'PERF_TEC':
            readableRole = 'Técnico';
            break;
          case 'PERF_FIN':
            readableRole = 'Finanzas';
            break;
          default:
            readableRole = roleCode;
        }
        return '$readableRole - $name';
      }
      return roleOption;
    }

    // Aplicar filtros específicos de esta pestaña
    final filtered = _applyFilters(
      problems,
      searchController.text,
      selectedRole,
      _selectedJobId,
    );

    return Column(
      children: [
        // Filtros en Acordeón
        ExpansionTile(
          title: const Text('Filtros'),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Column(
                children: [
                  TextField(
                    controller: searchController,
                    decoration: const InputDecoration(
                      labelText: 'Buscar problema',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Rol - Reportado por',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 0,
                      ),
                    ),
                    items: roleOptions
                        .map(
                          (rol) => DropdownMenuItem(
                            value: rol,
                            child: Text(formatRoleOption(rol)),
                          ),
                        )
                        .toList(),
                    onChanged: onRoleChanged,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    value: _selectedJobId,
                    decoration: const InputDecoration(
                      labelText: 'Trabajo',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 0,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Todos')),
                      ...myAssignments.map((a) {
                        // Obtener título
                        String title = a.tituloTrabajo;
                        if (title.isEmpty) {
                          try {
                            final job = trabajosVM.trabajos.firstWhere(
                              (j) => j.id == a.trabajoId,
                            );
                            title = job.titulo;
                          } catch (_) {
                            title = 'Trabajo ${a.trabajoId}';
                          }
                        }
                        // Formatear fecha
                        final date = a.fechaInicio;
                        final dateStr =
                            '${date.day}/${date.month}/${date.year}';

                        return DropdownMenuItem(
                          value: a.id, // Usamos el ID de la asignación
                          child: Text(
                            '$title - $dateStr',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _selectedJobId = val;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
        // Lista de problemas
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text(emptyMessage))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final problema = filtered[index];
                    return _ProblemCard(
                      problem: problema,
                      role: widget.role,
                      trabajos: trabajosVM.trabajos,
                      gastos: gastosVM.gastos,
                      trabajosAsignados: trabajosAsignadosVM.trabajos,
                      onTap: () => _showProblemDetails(context, problema),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final problemasVM = context.watch<ProblemasViewModel>();
    final trabajosAsignadosVM = context.watch<TrabajosAsignadosViewModel>();
    final userId = context.watch<UserSessionProvider>().userId;

    // Obtener asignaciones relevantes para el usuario actual
    List<TrabajoAsignado> myAssignments = [];
    if (widget.role == 'PERF_ADMIN') {
      myAssignments = trabajosAsignadosVM.trabajos;
    } else if (widget.role == 'PERF_TEC') {
      myAssignments = trabajosAsignadosVM.trabajos
          .where((t) => t.tecnicosAsignados.contains(userId))
          .toList();
    }

    // Filtrar problemas base
    final List<Problema> baseProblems = widget.role == 'PERF_ADMIN'
        ? problemasVM.problemas
        : problemasVM.problemas.where((p) {
            // 1. Reportado por el usuario
            if (p.reporterName == widget.userName) return true;

            // 2. Técnico asignado: Ver si el problema pertenece a uno de mis trabajos
            if (widget.role == 'PERF_TEC') {
              // Caso A: Vinculado a una asignación específica
              if (p.trabajoAsignadoId.isNotEmpty) {
                if (myAssignments.any((a) => a.id == p.trabajoAsignadoId)) {
                  return true;
                }
              }

              // Caso B: Vinculado a un trabajo genérico
              if (p.trabajoId.isNotEmpty) {
                if (myAssignments.any((a) => a.trabajoId == p.trabajoId)) {
                  return true;
                }
              }

              // Caso C: Referencia
              if (p.referenciaTipo == 'Trabajo' && p.referenciaId != null) {
                if (myAssignments.any((a) => a.id == p.referenciaId))
                  return true;
                if (myAssignments.any((a) => a.trabajoId == p.referenciaId))
                  return true;
              }
            }
            return false;
          }).toList();

    // Separar en pendientes e historial (solo resueltos)
    final List<Problema> pendingProblems = baseProblems
        .where((p) => !p.resolved)
        .toList();

    final List<Problema> historyProblems = baseProblems
        .where((p) => p.resolved)
        .toList();

    // Construir lista de roles únicos para el filtro de rol (Rol - Nombre)
    final Set<String> roleSet = baseProblems
        .map((p) => '${p.reporterRole} - ${p.reporterName}')
        .toSet();
    final List<String> roleOptions = ['Todos', ...roleSet];

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.problemsPageTitle),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pendientes'),
              Tab(text: 'Resueltos'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Pestaña Pendientes
            _buildTabContent(
              problems: pendingProblems,
              searchController: _pendingSearchController,
              selectedRole: _pendingSelectedRole,
              roleOptions: roleOptions,
              onRoleChanged: (val) {
                if (val != null) setState(() => _pendingSelectedRole = val);
              },
              emptyMessage: 'No hay problemas pendientes.',
              myAssignments: myAssignments,
            ),
            // Pestaña Historial
            _buildTabContent(
              problems: historyProblems,
              searchController: _historySearchController,
              selectedRole: _historySelectedRole,
              roleOptions: roleOptions,
              onRoleChanged: (val) {
                if (val != null) setState(() => _historySelectedRole = val);
              },
              emptyMessage: 'No hay problemas en el historial.',
              myAssignments: myAssignments,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            // Mostrar el diálogo reutilizable para reportar problema.
            final empresaId = context.read<UserSessionProvider>().empresaId;
            final trabajosVM = context.read<TrabajosViewModel>();
            final gastosVM = context.read<GastosViewModel>();
            final trabajosAsignadosVM = context
                .read<TrabajosAsignadosViewModel>();

            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              enableDrag: false,
              isDismissible: false,
              builder: (_) => DialogoReporteProblema(
                userName: widget.userName,
                role: widget.role,
                jobs: trabajosVM.trabajos,
                gastos: gastosVM.gastos,
                trabajosAsignados: trabajosAsignadosVM.trabajos,
                onSave: (problema) {
                  // Agregar el problema al ViewModel correspondiente.
                  final p = problema.copyWith(empresaId: empresaId);
                  problemasVM.agregar(p);
                },
              ),
            );
          },
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

/// Tarjeta para mostrar un problema individual en la lista.
class _ProblemCard extends StatelessWidget {
  const _ProblemCard({
    required this.problem,
    required this.role,
    required this.trabajos,
    required this.gastos,
    required this.trabajosAsignados,
    this.onTap,
  });

  final Problema problem;
  final String role;
  final List<Job> trabajos;
  final List<Gasto> gastos;
  final List<TrabajoAsignado> trabajosAsignados;
  final VoidCallback? onTap;

  // Helper para formatear roles
  String formatRole(String role) {
    switch (role) {
      case 'PERF_ADMIN':
        return 'Administrador';
      case 'PERF_TEC':
        return 'Técnico';
      case 'PERF_FIN':
        return 'Finanzas';
      default:
        return role;
    }
  }

  String _getResolverName(Problema problem, UsuariosViewModel usuariosVM) {
    if (!problem.resuelto) return '';
    // Usar resueltoPorId si existe, sino fallback a actualizadoPorId (legacy)
    final idToUse = problem.resueltoPorId.isNotEmpty
        ? problem.resueltoPorId
        : problem.actualizadoPorId;

    if (idToUse.isEmpty) return '';

    try {
      final user = usuariosVM.usuarios.firstWhere((u) => u.id == idToUse);
      return user.nombre;
    } catch (_) {
      return idToUse;
    }
  }

  String _getResolverRole(Problema problem, UsuariosViewModel usuariosVM) {
    if (!problem.resuelto) return '';
    // Usar resueltoPorId si existe, sino fallback a actualizadoPorId (legacy)
    final idToUse = problem.resueltoPorId.isNotEmpty
        ? problem.resueltoPorId
        : problem.actualizadoPorId;

    if (idToUse.isEmpty) return '';

    try {
      final user = usuariosVM.usuarios.firstWhere((u) => u.id == idToUse);
      return user.perfilId;
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Obtener ViewModel de usuarios para buscar nombres por ID
    final usuariosVM = context.read<UsuariosViewModel>();

    // Buscar usuario reportante
    Usuario? reportante;
    try {
      if (problem.reportadoPorId.isNotEmpty) {
        reportante = usuariosVM.usuarios.firstWhere(
          (u) => u.id == problem.reportadoPorId,
        );
      }
    } catch (_) {
      reportante = null;
    }

    final nombreReportante = reportante?.nombre ?? problem.nombreReportante;
    final rolReportante = reportante?.perfilId ?? problem.rolReportante;

    // Construir texto de referencia según el tipo.
    String refText = 'Tipo: ${problem.referenciaTipo}';
    if (problem.referenciaTipo == 'Trabajo' && problem.referenciaId != null) {
      // Primero buscar en asignaciones concretas.
      TrabajoAsignado? asig;
      try {
        asig = trabajosAsignados.firstWhere(
          (a) => a.id == problem.referenciaId,
        );
      } catch (_) {
        asig = null;
      }
      if (asig != null) {
        String titulo = asig.tituloTrabajo;
        if (titulo.isEmpty) {
          try {
            final job = trabajos.firstWhere((j) => j.id == asig!.trabajoId);
            titulo = job.titulo;
          } catch (_) {
            titulo = 'Trabajo ${asig.trabajoId}';
          }
        }
        final date = asig.fechaInicio;
        final dateStr = '${date.day}/${date.month}/${date.year}';
        refText = 'Trabajo asignado: $titulo - $dateStr';
      } else {
        // Fallback: buscar en catálogo de trabajos por id
        final matching = trabajos
            .where((t) => t.id == problem.referenciaId)
            .toList();
        if (matching.isNotEmpty) {
          final job = matching.first;
          refText = 'Trabajo: ${job.titulo}';
        } else {
          refText = 'Trabajo id ${problem.referenciaId}';
        }
      }
    } else if (problem.referenciaTipo == 'Gasto' &&
        problem.referenciaId != null) {
      final matching = gastos
          .where((g) => g.id == problem.referenciaId)
          .toList();
      if (matching.isNotEmpty) {
        final gasto = matching.first;
        refText = 'Gasto: \$${gasto.monto.toStringAsFixed(2)}';
      } else {
        refText = 'Gasto id ${problem.referenciaId}';
      }
    }

    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    problem.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Reportado por: $nombreReportante (${formatRole(rolReportante)})',
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 4),
            if (problem.referenciaTipo == 'Trabajo' &&
                problem.referenciaId != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(refText, style: const TextStyle(fontSize: 12)),
              ),
            if (problem.resuelto)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Builder(
                  builder: (context) {
                    final rName = _getResolverName(problem, usuariosVM);
                    final rRole = _getResolverRole(problem, usuariosVM);
                    final rRoleStr = rRole.isNotEmpty
                        ? ' (${formatRole(rRole)})'
                        : '';
                    return Text(
                      'Resuelto por: $rName$rRoleStr',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.green,
                        fontStyle: FontStyle.italic,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
