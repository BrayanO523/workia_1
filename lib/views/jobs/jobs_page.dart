import 'package:flutter/material.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/views/jobs/job_form_page.dart';
import 'package:anubis_gpt_logo/views/jobs/job_detail_page.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:anubis_gpt_logo/models/problem.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/gastos_viewmodel.dart';
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';

// Importar dropdown_search para filtros con búsqueda.
import 'package:dropdown_search/dropdown_search.dart';

/// Page that displays and manages a list of jobs.  Users can
/// search through existing jobs, view details, edit or delete
/// them, and create new jobs.  Data is stored in memory via
/// [JobsController]; when connected to a backend, this controller
/// should be replaced with one that persists data to Firestore.
class JobsPage extends StatefulWidget {
  const JobsPage({super.key, required this.role, required this.userName});
  /// Rol del usuario actual.  Se utiliza para determinar si
  /// puede crear nuevos trabajos y ver información sensible como
  /// el costo.
  final String role;

  /// Nombre de usuario actual.  Se utiliza para asociar actividades
  /// registradas y para pasar a la página de detalle del trabajo.
  final String userName;

  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> {
  // Controlador de búsqueda para filtrar trabajos.
  final TextEditingController _searchController = TextEditingController();

  // Variables para manejar filtros de estado.  Por defecto no hay filtros.
  bool _filtrosVisibles = false;
  String _estadoFiltro = 'Todos';

  /// Construye el panel de filtros para la página de trabajos.  Se
  /// devuelve un DropdownSearch que permite elegir entre todos los
  /// estados disponibles.  Al cambiar la selección actualiza el
  /// estado interno [_estadoFiltro].
  Widget _buildFilterPanel() {
    return DropdownSearch<String>(
      items: (String filter, LoadProps? loadProps) => const [
        'Todos',
        'Pendiente',
        'En Progreso',
        'Completo',
        'Cancelado'
      ],
      selectedItem: _estadoFiltro == 'Todos' ? null : _estadoFiltro,
      decoratorProps: const DropDownDecoratorProps(
        decoration: InputDecoration(
          labelText: 'Estado',
          border: OutlineInputBorder(),
          isDense: true,
        ),
      ),
      popupProps: const PopupProps.menu(showSearchBox: true),
      onChanged: (String? value) {
        setState(() {
          _estadoFiltro = value ?? 'Todos';
        });
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    // Cargar trabajos después del primer frame para inicializar la lista
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TrabajosViewModel>().cargarTrabajos();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    // Delegar la búsqueda al ViewModel.  Si la consulta está vacía
    // se restablece la lista completa.
    context.read<TrabajosViewModel>().buscar(query);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Trabajos'),
          actions: [
            // Icono de notificaciones para ver problemas.  Utiliza
            // un diálogo similar al de AgendaPage.  Técnicos y
            // finanzas ven sus problemas y pueden crear uno nuevo;
            // administradores ven todos los problemas.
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
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Búsqueda y filtro
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Buscar trabajo',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(
                      _filtrosVisibles ? Icons.filter_alt_off : Icons.filter_alt,
                      color: Colors.grey,
                    ),
                    tooltip: _filtrosVisibles
                        ? 'Ocultar filtros'
                        : 'Mostrar filtros',
                    onPressed: () {
                      setState(() {
                        _filtrosVisibles = !_filtrosVisibles;
                      });
                    },
                  ),
                ],
              ),
              // Panel de filtros animado para el estado de los trabajos.  Se
              // oculta o muestra suavemente mediante un AnimatedSwitcher
              // combinado con SizeTransition.
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) {
                  return SizeTransition(
                    sizeFactor: animation,
                    axisAlignment: -1.0,
                    child: child,
                  );
                },
                child: _filtrosVisibles
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8.0, bottom: 12.0),
                        child: _buildFilterPanel(),
                      )
                    : const SizedBox.shrink(),
              ),
              // Agregar espacio cuando los filtros no están visibles
              if (!_filtrosVisibles) const SizedBox(height: 12),
              Expanded(
                child: Consumer<TrabajosViewModel>(
                  builder: (context, viewModel, child) {
                    // Aplicar el filtro de estado sobre la lista del view model
                    final listaBase = viewModel.trabajos;
                    final listaFiltrada = listaBase.where((job) {
                      if (_estadoFiltro != 'Todos') {
                        final estadoNormalizado = job.estado.replaceAll('_', ' ');
                        return estadoNormalizado == _estadoFiltro;
                      }
                      return true;
                    }).toList();
                    return ListView.builder(
                      itemCount: listaFiltrada.length,
                      itemBuilder: (context, index) {
                        final job = listaFiltrada[index];
                        return _JobListItem(
                          job: job,
                          role: widget.role,
                          onTap: () async {
                            // Capturar el ViewModel antes de navegar para evitar usar context después del await
                            final trabajosVM = context.read<TrabajosViewModel>();
                            // Abrir página de detalle y recargar al volver
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => JobDetailPage(
                                  job: job,
                                  role: widget.role,
                                  userName: widget.userName,
                                ),
                              ),
                            );
                            // Recargar trabajos después de volver usando el ViewModel capturado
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
        floatingActionButton: (widget.role == 'PERF_TEC')
            ? null
            : FloatingActionButton(
                onPressed: () async {
                  // Capturar el ViewModel antes de navegar
                  final trabajosVM = context.read<TrabajosViewModel>();
                  // Navegar al formulario de trabajo para un nuevo trabajo
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => JobFormPage(
                        job: null,
                        role: widget.role,
                      ),
                    ),
                  );
                  // Recargar trabajos después de agregar usando el ViewModel capturado
                  await trabajosVM.cargarTrabajos();
                },
                child: const Icon(Icons.add),
              ),
      ),
    );
  }

  /// Muestra un diálogo con el listado de problemas de acuerdo al
  /// rol.  Este método ya no se utiliza tras la refactorización que
  /// centraliza los problemas en `ProblemsPage`.  Se conserva como
  /// referencia.  La anotación `unused_element` evita advertencias
  /// del analizador.
  // ignore: unused_element
  void _openProblemsDialog(BuildContext context) {
    final problemasVM = context.read<ProblemasViewModel>();
    // Para obtener detalles de trabajos y gastos en el listado y en el
    // formulario de referencia, obtenemos los view models aquí.  Estos
    // se utilizarán tanto en la rama de administrador como en la rama
    // de técnico/finanzas.
    final trabajosVM = context.read<TrabajosViewModel>();
    final gastosVM = context.read<GastosViewModel>();

    if (widget.role == 'PERF_ADMIN') {
      // Administrador: mostrar diálogo con todos los problemas.  Se
      // incluyen detalles del reportero y la referencia asociada.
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
                            // Construir texto de referencia para mostrar
                            String refText = 'Tipo: ${p.referenciaTipo}';
                            if (p.referenciaTipo == 'Trabajo' && p.referenciaId != null) {
                              // Buscar el trabajo por ID usando where para obtener el primero
                              final matchingJobs = trabajosVM.trabajos
                                  .where((j) => j.id == p.referenciaId)
                                  .toList();
                              final job = matchingJobs.isNotEmpty ? matchingJobs.first : null;
                              if (job != null) {
                                refText = 'Trabajo: ${job.titulo}';
                              } else {
                                refText = 'Trabajo id ${p.referenciaId}';
                              }
                            } else if (p.referenciaTipo == 'Gasto' && p.referenciaId != null) {
                              // Buscar el gasto por ID de manera similar.
                              final matchingGastos = gastosVM.gastos
                                  .where((g) => g.id == p.referenciaId)
                                  .toList();
                              final gasto = matchingGastos.isNotEmpty ? matchingGastos.first : null;
                              if (gasto != null) {
                                refText = 'Gasto: \$${gasto.monto.toStringAsFixed(2)}';
                              } else {
                                refText = 'Gasto id ${p.referenciaId}';
                              }
                            }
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
                                  const SizedBox(height: 4),
                                  // Mostrar el reportero y su rol
                                  Text('Reportado por: ${p.reporterName} (${p.reporterRole})',
                                      style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12)),
                                  // Mostrar la referencia asociada, si existe
                                  if (p.referenciaTipo != 'Otro')
                                    Text('Referencia: $refText',
                                        style: const TextStyle(color: Colors.black87, fontSize: 12)),
                                  if (p.address != null && p.address!.isNotEmpty)
                                    Text('Dirección: ${p.address!}',
                                        style: const TextStyle(color: Colors.black54)),
                                  // Las acciones de ignorar y resolver se eliminaron.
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
      // Técnico o finanzas: mostrar sus problemas e incluir un formulario
      // para reportar uno nuevo.  El tipo de referencia se determina
      // automáticamente según el rol del usuario: 'Trabajo' para
      // técnicos, 'Gasto' para finanzas y 'Otro' para otros roles.
      final List<Problem> myProblems = problemasVM.problemas
          .where((p) => p.reporterName == widget.userName)
          .toList();
      // Listas para construir opciones de referencia
      final trabajos = trabajosVM.trabajos;
      final gastos = gastosVM.gastos;
      // Determinar el tipo de referencia por defecto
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
      // Conservar el contexto raíz para mostrar mensajes fuera del diálogo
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
              // Genera la lista de elementos para el segundo desplegable según el tipo seleccionado.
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
                              // Construir texto de referencia para mostrar al usuario
                              String refText = 'Tipo: ${p.referenciaTipo}';
                              if (p.referenciaTipo == 'Trabajo' && p.referenciaId != null) {
                                // Buscar el trabajo en la lista de trabajos usando where
                                final matchingJobs = trabajos
                                    .where((j) => j.id == p.referenciaId)
                                    .toList();
                                final job = matchingJobs.isNotEmpty ? matchingJobs.first : null;
                                if (job != null) {
                                  refText = 'Trabajo: ${job.titulo}';
                                } else {
                                  refText = 'Trabajo id ${p.referenciaId}';
                                }
                              } else if (p.referenciaTipo == 'Gasto' && p.referenciaId != null) {
                                // Buscar el gasto en la lista de gastos
                                final matchingGastos = gastos
                                    .where((g) => g.id == p.referenciaId)
                                    .toList();
                                final gasto = matchingGastos.isNotEmpty ? matchingGastos.first : null;
                                if (gasto != null) {
                                  refText = 'Gasto: \$${gasto.monto.toStringAsFixed(2)}';
                                } else {
                                  refText = 'Gasto id ${p.referenciaId}';
                                }
                              }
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
                                    const SizedBox(height: 4),
                                    if (p.referenciaTipo != 'Otro')
                                      Text('Referencia: $refText',
                                          style: const TextStyle(fontSize: 12)),
                                    if (p.address != null && p.address!.isNotEmpty)
                                      Text('Dirección: ${p.address!}',
                                          style:
                                              const TextStyle(color: Colors.black54, fontSize: 12)),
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
                      // Mostrar el tipo de referencia predeterminado según el rol
                      Align(
                        alignment: Alignment.centerLeft,
                        // Mostrar el tipo de referencia seleccionado (fijo según el rol).
                              child: Text('Tipo de referencia: $selectedTipo',
                                  style: Theme.of(context).textTheme.bodyMedium),
                      ),
                      const SizedBox(height: 8),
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
                        // Actualizar la lista local y limpiar campos para permitir
                        // reportar más problemas sin cerrar el diálogo.
                        setStateDialog(() {
                          myProblems.add(nuevo);
                          titleController.clear();
                          detailsController.clear();
                          addressController.clear();
                          imageController.clear();
                          selectedTipo = defaultTipo;
                          selectedRefId = null;
                        });
                        // No mostramos SnackBar dentro del diálogo.
                        // El nuevo problema aparecerá en la lista inmediatamente.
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

/// List tile representing a single job.  Displays the job title,
/// client, date range and status.  A color-coded chip indicates
/// the status.  Tapping the tile triggers the provided [onTap]
/// callback.
class _JobListItem extends StatelessWidget {
  const _JobListItem({
    required this.job,
    required this.onTap,
    required this.role,
  });
  final Job job;
  final VoidCallback onTap;
  final String role;

  @override
  Widget build(BuildContext context) {
    Color statusColor(String status) {
      // Normalizar el estado reemplazando guiones bajos por espacios para
      // compatibilidad con valores que provienen de Firestore como
      // 'En_progreso' o 'Finalizado'.
      final normalized = status.replaceAll('_', ' ');
      switch (normalized) {
        case 'En Progreso':
          return Colors.orange;
        case 'Completo':
        case 'Finalizado':
          return Colors.green;
        case 'Cancelado':
          return Colors.red;
        default:
          return Colors.blue;
      }
    }

    final bool canEdit = role != 'PERF_TEC';
    final bool showCost = role != 'PERF_TEC' && job.costo > 0;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.work)),
        title: Text(job.titulo),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${job.cliente} • ${job.rangoFechas}'),
            if (showCost)
              Text(
                'Costo: \$${job.costo.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 12, color: Colors.black87),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Chip(
              label: Text(job.estado),
              backgroundColor: statusColor(job.estado),
            ),
            if (canEdit) ...[
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.grey),
                tooltip: 'Editar trabajo',
                onPressed: () async {
                  final trabajosVM = context.read<TrabajosViewModel>();
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => JobFormPage(job: job, role: role),
                    ),
                  );
                  await trabajosVM.cargarTrabajos();
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.grey),
                tooltip: 'Eliminar trabajo',
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) {
                      return AlertDialog(
                        title: const Text('Eliminar trabajo'),
                        content: Text(
                          '¿Está seguro de que desea cancelar el trabajo "${job.titulo}"?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancelar'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Eliminar'),
                          ),
                        ],
                      );
                    },
                  );
                  if (confirm == true) {
                    final trabajosVM = context.read<TrabajosViewModel>();
                    await trabajosVM.cancelar(job.id);
                  }
                },
              ),
            ],
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}