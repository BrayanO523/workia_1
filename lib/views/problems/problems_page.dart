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
import '../../presentation/providers/user_session_provider.dart';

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

  // Roles seleccionados independientes
  String _pendingSelectedRole = 'Todos';
  String _historySelectedRole = 'Todos';

  @override
  void initState() {
    super.initState();
    // Listeners para actualizar la UI al escribir
    _pendingSearchController.addListener(() => setState(() {}));
    _historySearchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _pendingSearchController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  /// Aplica filtros a una lista de problemas
  List<Problem> _applyFilters(
    List<Problem> problems,
    String query,
    String role,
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

    // Filtrar por rol
    if (role != 'Todos') {
      list = list.where((p) => p.reporterRole == role).toList();
    }

    return list;
  }

  /// Verifica si el usuario actual es técnico asignado al trabajo
  bool _esTecnicoAsignado(Problem problem) {
    if (widget.role != 'PERF_TEC') return false;

    final trabajosAsignadosVM = context.read<TrabajosAsignadosViewModel>();

    // Caso A: Problema vinculado a una asignación específica
    if (problem.trabajoAsignadoId.isNotEmpty) {
      try {
        final trabajo = trabajosAsignadosVM.trabajos.firstWhere(
          (t) => t.id == problem.trabajoAsignadoId,
        );
        if (trabajo.tecnicosAsignados.contains(widget.userName)) {
          return true;
        }
      } catch (_) {}
    }

    // Caso B: Problema vinculado a un trabajo genérico
    if (problem.trabajoId.isNotEmpty) {
      final tieneAsignacion = trabajosAsignadosVM.trabajos.any(
        (t) =>
            t.trabajoId == problem.trabajoId &&
            t.tecnicosAsignados.contains(widget.userName),
      );
      if (tieneAsignacion) return true;
    }

    return false;
  }

  /// Confirmar y marcar como resuelto
  Future<void> _confirmarResolver(BuildContext context, Problem problem) async {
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
      await problemasVM.resolver(problem.id, empresaId, widget.userName);
    }
  }

  /// Muestra los detalles completos de un problema en un diálogo.
  void _showProblemDetails(BuildContext context, Problem problem) {
    final trabajosVM = context.read<TrabajosViewModel>();
    final gastosVM = context.read<GastosViewModel>();
    final trabajosAsignadosVM = context.read<TrabajosAsignadosViewModel>();
    // Construir texto de referencia según el tipo.
    String refText = 'Tipo: ${problem.referenciaTipo}';
    if (problem.referenciaTipo == 'Trabajo' && problem.referenciaId != null) {
      // Interpretar la referencia como una asignación de trabajo en lugar
      // de un trabajo genérico.  Buscamos primero en las asignaciones
      // disponibles; si no se encuentra, se utiliza el catálogo de trabajos
      // como fallback.
      TrabajoAsignado? asignacion;
      try {
        asignacion = trabajosAsignadosVM.trabajos.firstWhere(
          (a) => a.id == problem.referenciaId,
        );
      } catch (_) {
        asignacion = null;
      }
      if (asignacion != null) {
        refText =
            'Trabajo asignado: '
            '${asignacion.tituloTrabajo.isNotEmpty ? asignacion.tituloTrabajo : asignacion.trabajoId}';
      } else {
        // Fallback: buscar en el catálogo de trabajos (por id de trabajo)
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
                    'Referencia: $refText',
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
                    'Reportado por: ${problem.reporterName} (${problem.reporterRole})',
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (problem.resuelto)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Resuelto por: ${problem.actualizadoPor}',
                      style: const TextStyle(
                        fontStyle: FontStyle.italic,
                        fontSize: 12,
                        color: Colors.green,
                      ),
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
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  /// Construye el contenido de una pestaña con sus propios filtros y lista
  Widget _buildTabContent({
    required List<Problem> problems,
    required TextEditingController searchController,
    required String selectedRole,
    required List<String> roleOptions,
    required Function(String?) onRoleChanged,
    required String emptyMessage,
  }) {
    final trabajosVM = context.read<TrabajosViewModel>();
    final gastosVM = context.read<GastosViewModel>();
    final trabajosAsignadosVM = context.read<TrabajosAsignadosViewModel>();

    // Aplicar filtros específicos de esta pestaña
    final filtered = _applyFilters(
      problems,
      searchController.text,
      selectedRole,
    );

    return Column(
      children: [
        // Filtros específicos
        Padding(
          padding: const EdgeInsets.all(16.0),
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
                  labelText: 'Rol del reportante',
                  border: OutlineInputBorder(),
                ),
                items: roleOptions
                    .map(
                      (rol) => DropdownMenuItem(value: rol, child: Text(rol)),
                    )
                    .toList(),
                onChanged: onRoleChanged,
              ),
            ],
          ),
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
    // Necesitamos escuchar cambios en asignaciones para filtrar correctamente
    // los problemas asignados al técnico.
    context.watch<TrabajosAsignadosViewModel>();

    // Filtrar problemas base según el rol del usuario (Admin ve todo, otros solo lo suyo)
    // Filtrar problemas base según el rol del usuario
    // Filtrar problemas base según el rol del usuario
    final List<Problem> baseProblems = widget.role == 'PERF_ADMIN'
        ? problemasVM.problemas
        : problemasVM.problemas.where((p) {
            // 1. Reportado por el usuario
            if (p.reporterName == widget.userName) return true;

            // 2. Técnico asignado (vía TrabajoAsignado específico)
            if (widget.role == 'PERF_TEC') {
              final trabajosAsignadosVM = context
                  .read<TrabajosAsignadosViewModel>();

              // Caso A: Problema vinculado a una asignación específica
              if (p.trabajoAsignadoId.isNotEmpty) {
                try {
                  final trabajo = trabajosAsignadosVM.trabajos.firstWhere(
                    (t) => t.id == p.trabajoAsignadoId,
                  );
                  if (trabajo.tecnicosAsignados.contains(widget.userName)) {
                    return true;
                  }
                } catch (_) {}
              }

              // Caso B: Problema vinculado a un trabajo genérico (verificar si tengo asignación activa de ese trabajo)
              if (p.trabajoId.isNotEmpty) {
                final tieneAsignacion = trabajosAsignadosVM.trabajos.any(
                  (t) =>
                      t.trabajoId == p.trabajoId &&
                      t.tecnicosAsignados.contains(widget.userName),
                );
                if (tieneAsignacion) return true;
              }
            }
            return false;
          }).toList();

    // Separar en pendientes e historial (solo resueltos)
    final List<Problem> pendingProblems = baseProblems
        .where((p) => !p.resolved)
        .toList();

    final List<Problem> historyProblems = baseProblems
        .where((p) => p.resolved)
        .toList();

    // Construir lista de roles únicos para el filtro de rol.
    final Set<String> roleSet = baseProblems.map((p) => p.reporterRole).toSet();
    final List<String> roleOptions = ['Todos', ...roleSet];

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Problemas'),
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

  final Problem problem;
  final String role;
  final List<Job> trabajos;
  final List<Gasto> gastos;
  final List<TrabajoAsignado> trabajosAsignados;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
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
        refText =
            'Trabajo asignado: '
            '${asig.tituloTrabajo.isNotEmpty ? asig.tituloTrabajo : asig.trabajoId}';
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

    // Determinar badge de estado
    Widget? statusBadge;
    if (problem.resuelto) {
      statusBadge = Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green),
        ),
        child: const Text(
          'Resuelto',
          style: TextStyle(
            fontSize: 10,
            color: Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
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
                if (statusBadge != null) ...[
                  const SizedBox(width: 8),
                  statusBadge,
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Reportado por: ${problem.reporterName}',
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 4),
            if (problem.referenciaTipo == 'Trabajo' &&
                problem.referenciaId != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Referencia: $refText',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
