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
  // Controlador de búsqueda para filtrar por título o detalles.
  final TextEditingController _searchController = TextEditingController();
  // Rol del reportante seleccionado para filtrar.  "Todos" indica
  // que no se aplica un filtro por rol.
  String _selectedRole = 'Todos';
  // Estado seleccionado para filtrar: Pendientes, Resueltos,
  // Ignorados o Todos.
  String _selectedStatus = 'Todos';

  @override
  void initState() {
    super.initState();
    // Al cambiar el texto de búsqueda, volver a construir la lista.
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Aplica los filtros de búsqueda, tipo y estado a la lista de problemas.
  List<Problem> _applyFilters(List<Problem> problems) {
    var list = problems;
    final query = _searchController.text.trim().toLowerCase();
    // Filtrar por texto en título o detalles.
    if (query.isNotEmpty) {
      list = list
          .where(
            (p) =>
                p.title.toLowerCase().contains(query) ||
                p.details.toLowerCase().contains(query),
          )
          .toList();
    }
    // Filtrar por rol del reportante si no es "Todos".
    if (_selectedRole != 'Todos') {
      list = list.where((p) => p.reporterRole == _selectedRole).toList();
    }
    // Filtrar por estado si no es "Todos".
    if (_selectedStatus != 'Todos') {
      if (_selectedStatus == 'Resueltos') {
        list = list.where((p) => p.resolved).toList();
      } else if (_selectedStatus == 'Ignorados') {
        list = list.where((p) => p.ignored).toList();
      } else if (_selectedStatus == 'Pendientes') {
        list = list.where((p) => !p.resolved && !p.ignored).toList();
      }
    }
    return list;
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
                if (widget.role == 'PERF_ADMIN')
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
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppLocalizations.of(context)!.closeButton),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final problemasVM = context.watch<ProblemasViewModel>();
    final trabajosVM = context.read<TrabajosViewModel>();
    final gastosVM = context.read<GastosViewModel>();
    final trabajosAsignadosVM = context.read<TrabajosAsignadosViewModel>();
    // Filtrar problemas según el rol.
    final List<Problem> baseProblems = widget.role == 'PERF_ADMIN'
        ? problemasVM.problemas
        : problemasVM.problemas
              .where((p) => p.reporterName == widget.userName)
              .toList();
    final List<Problem> filtered = _applyFilters(baseProblems);

    // Construir lista de roles únicos para el filtro de rol.  Si no se
    // encuentra ningún rol distinto, sólo se mostrará 'Todos'.
    final Set<String> roleSet = baseProblems.map((p) => p.reporterRole).toSet();
    final List<String> roleOptions = ['Todos', ...roleSet];
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.problemsPageTitle),
      ),
      body: Column(
        children: [
          // Filtros de búsqueda y selección.
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(
                      context,
                    )!.searchProblemPlaceholder,
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedRole,
                        decoration: InputDecoration(
                          labelText: AppLocalizations.of(
                            context,
                          )!.reporterRoleLabel,
                          border: const OutlineInputBorder(),
                        ),
                        items: roleOptions
                            .map(
                              (rol) => DropdownMenuItem(
                                value: rol,
                                child: Text(rol),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedRole = value);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedStatus,
                        decoration: InputDecoration(
                          labelText: AppLocalizations.of(context)!.statusLabel,
                          border: const OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Todos',
                            child: Text('Todos'),
                          ),
                          DropdownMenuItem(
                            value: 'Pendientes',
                            child: Text('Pendientes'),
                          ),
                          DropdownMenuItem(
                            value: 'Resueltos',
                            child: Text('Resueltos'),
                          ),
                          DropdownMenuItem(
                            value: 'Ignorados',
                            child: Text('Ignorados'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedStatus = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      AppLocalizations.of(context)!.noProblemsFilterMessage,
                    ),
                  )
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
      ),
      floatingActionButton: widget.role == 'PERF_ADMIN'
          ? null
          : FloatingActionButton(
              onPressed: () {
                // Mostrar el diálogo reutilizable para reportar problema.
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
                      problemasVM.agregar(problema);
                    },
                  ),
                );
              },
              child: const Icon(Icons.add),
            ),
    );
  }
}

/// Tarjeta para mostrar un problema individual en la lista.  Esta
/// tarjeta es táctil para permitir abrir un diálogo con los
/// detalles completos al pulsarla.  Se encarga de construir el
/// texto de referencia en función del tipo e identificador
/// relacionados.  La tarjeta muestra título, detalles, referencia
/// (si aplica), dirección e imagen, así como el reportante si el
/// rol actual es administrador.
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
            Text(
              problem.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(problem.details),
            if (problem.referenciaTipo != 'Otro')
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Referencia: $refText',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            if (problem.address != null && problem.address!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Dirección: ${problem.address!}',
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ),
            if (problem.imagePath != null && problem.imagePath!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Imagen: ${problem.imagePath!}',
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ),
            if (role == 'PERF_ADMIN')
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
          ],
        ),
      ),
    );
  }
}
