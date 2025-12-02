import 'package:flutter/material.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/views/jobs/job_form_page.dart';
import 'package:anubis_gpt_logo/views/jobs/job_detail_page.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:anubis_gpt_logo/models/problem.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/gastos_viewmodel.dart';
import 'package:anubis_gpt_logo/models/gasto.dart';
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';

import 'package:dropdown_search/dropdown_search.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:anubis_gpt_logo/models/usuario.dart';

/// Page that displays and manages a list of jobs.  Users can
/// search through existing jobs, view details, edit or delete
/// them, and create new jobs.  Data is stored in memory via
/// [JobsController]; when connected to a backend, this controller
/// should be replaced with one that persists data to Firestore.
class JobsPage extends StatefulWidget {
  const JobsPage({
    super.key,
    required this.role,
    required this.userName,
    required this.empresaId,
  });

  /// Rol del usuario actual.  Se utiliza para determinar si
  /// puede crear nuevos trabajos y ver información sensible como
  /// el costo.
  final String role;

  /// Nombre de usuario actual.  Se utiliza para asociar actividades
  /// registradas y para pasar a la página de detalle del trabajo.
  final String userName;

  /// Identificador de la empresa actual.
  final String empresaId;

  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> {
  // Controlador de búsqueda para filtrar trabajos.
  final TextEditingController _searchController = TextEditingController();

  // Filtros
  bool _filtrosVisibles = false;
  String _statusFilter = 'Todos';
  String _clientFilter = 'Todos';
  String _techFilter = 'Todos';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    // Cargar trabajos después del primer frame para inicializar la lista
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TrabajosViewModel>().cargarTrabajos(widget.empresaId);
      context.read<ClientesViewModel>().cargarClientes(widget.empresaId);
      context.read<UsuariosViewModel>().cargarUsuarios(widget.empresaId);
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
    context.read<TrabajosViewModel>().buscar(query, widget.empresaId);
  }

  @override
  Widget build(BuildContext context) {
    // Obtain localized strings
    final t = AppLocalizations.of(context)!;
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          // Use localized title for jobs page
          title: Text(t.jobsTitle),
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
                      decoration: InputDecoration(
                        labelText: t.searchJobLabel,
                        prefixIcon: const Icon(Icons.search),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(
                      _filtrosVisibles
                          ? Icons.filter_alt_off
                          : Icons.filter_alt,
                    ),
                    tooltip: _filtrosVisibles
                        ? t.hideFiltersTooltip
                        : t.showFiltersTooltip,
                    onPressed: () {
                      setState(() {
                        _filtrosVisibles = !_filtrosVisibles;
                      });
                    },
                  ),
                ],
              ),
              // Panel de filtros con animación
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) {
                  return SizeTransition(
                    sizeFactor: animation,
                    axisAlignment: -1.0,
                    child: child,
                  );
                },
                layoutBuilder: (currentChild, previousChildren) {
                  return Stack(
                    alignment: Alignment.topCenter,
                    children: <Widget>[
                      ...previousChildren,
                      if (currentChild != null) currentChild,
                    ],
                  );
                },
                child: _filtrosVisibles
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8.0, bottom: 12.0),
                        child: Column(
                          children: [
                            // Filtro de Estado
                            DropdownSearch<String>(
                              items: (filter, _) => [
                                'Todos',
                                'Pendiente',
                                'En proceso',
                                'Terminado',
                                'Cancelado',
                              ],
                              itemAsString: (item) {
                                if (item == 'Todos') return t.allOption;
                                if (item == 'Pendiente') return t.pendingStatus;
                                if (item == 'En proceso')
                                  return t.inProgressStatus;
                                if (item == 'Terminado')
                                  return t.completedStatus;
                                if (item == 'Cancelado')
                                  return t.cancelledStatus;
                                return item;
                              },
                              selectedItem: _statusFilter == 'Todos'
                                  ? null
                                  : _statusFilter,
                              decoratorProps: DropDownDecoratorProps(
                                decoration: InputDecoration(
                                  labelText: t.filterByStatusLabel,
                                  border: const OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                              popupProps: const PopupProps.menu(
                                fit: FlexFit.loose,
                              ),
                              onChanged: (value) {
                                setState(() {
                                  _statusFilter = value ?? 'Todos';
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            // Filtro de Cliente
                            Consumer<ClientesViewModel>(
                              builder: (context, clientesVM, child) {
                                return DropdownSearch<String>(
                                  items: (filter, _) {
                                    final all = [
                                      'Todos',
                                      ...clientesVM.clientes.map(
                                        (c) => c.nombre,
                                      ),
                                    ];
                                    if (filter.isEmpty) return all;
                                    return all
                                        .where(
                                          (e) => e.toLowerCase().contains(
                                            filter.toLowerCase(),
                                          ),
                                        )
                                        .toList();
                                  },
                                  itemAsString: (item) =>
                                      item == 'Todos' ? t.allOption : item,
                                  selectedItem: _clientFilter == 'Todos'
                                      ? null
                                      : _clientFilter,
                                  decoratorProps: DropDownDecoratorProps(
                                    decoration: InputDecoration(
                                      labelText: t.clientLabel,
                                      border: const OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                  popupProps: const PopupProps.menu(
                                    showSearchBox: true,
                                    fit: FlexFit.loose,
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      _clientFilter = value ?? 'Todos';
                                    });
                                  },
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            // Filtro de Técnico
                            Consumer<UsuariosViewModel>(
                              builder: (context, usuariosVM, child) {
                                return DropdownSearch<String>(
                                  items: (filter, _) {
                                    final all = [
                                      'Todos',
                                      ...usuariosVM.usuarios.map(
                                        (u) => u.nombre,
                                      ),
                                    ];
                                    if (filter.isEmpty) return all;
                                    return all
                                        .where(
                                          (e) => e.toLowerCase().contains(
                                            filter.toLowerCase(),
                                          ),
                                        )
                                        .toList();
                                  },
                                  itemAsString: (item) =>
                                      item == 'Todos' ? t.allOption : item,
                                  selectedItem: _techFilter == 'Todos'
                                      ? null
                                      : _techFilter,
                                  decoratorProps: DropDownDecoratorProps(
                                    decoration: InputDecoration(
                                      labelText: t.technicianLabel,
                                      border: const OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                  popupProps: const PopupProps.menu(
                                    showSearchBox: true,
                                    fit: FlexFit.loose,
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      _techFilter = value ?? 'Todos';
                                    });
                                  },
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              // Agregar un espacio vertical constante cuando los filtros están ocultos
              if (!_filtrosVisibles) const SizedBox(height: 12),
              Expanded(
                child: Consumer<TrabajosViewModel>(
                  builder: (context, viewModel, child) {
                    // Filtrar la lista de trabajos
                    final usuariosVM = context.read<UsuariosViewModel>();
                    final listaFiltrada = viewModel.trabajos.where((job) {
                      // Filtro de estado
                      if (_statusFilter != 'Todos' &&
                          job.estado != _statusFilter) {
                        return false;
                      }
                      // Filtro de cliente
                      if (_clientFilter != 'Todos') {
                        final clientMatch =
                            job.cliente == _clientFilter ||
                            job.clientesAsignados.contains(_clientFilter);
                        if (!clientMatch) return false;
                      }
                      // Filtro de técnico
                      if (_techFilter != 'Todos') {
                        final techMatch = job.empleadosAsignados.any((id) {
                          final user = usuariosVM.usuarios.firstWhere(
                            (u) => u.id == id,
                            orElse: () => Usuario(
                              id: '',
                              authUid: '',
                              nombre: '',
                              email: '',
                              idEmpresa: '',
                              perfilId: '',
                            ),
                          );
                          return user.nombre == _techFilter;
                        });
                        if (!techMatch) return false;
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
                            final trabajosVM = context
                                .read<TrabajosViewModel>();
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
                            await trabajosVM.cargarTrabajos(widget.empresaId);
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
                      builder: (_) => JobFormPage(job: null, role: widget.role),
                    ),
                  );
                  // Recargar trabajos después de agregar usando el ViewModel capturado
                  await trabajosVM.cargarTrabajos(widget.empresaId);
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
    final t = AppLocalizations.of(context)!;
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
                title: Text(t.reportProblemTitle),
                content: SizedBox(
                  width: double.maxFinite,
                  child: problems.isEmpty
                      ? Text(t.noReportedProblemsMessage)
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: problems.length,
                          itemBuilder: (context, index) {
                            final p = problems[index];
                            // Construir texto de referencia para mostrar
                            String refText =
                                '${t.typeLabel}: ${p.referenciaTipo}';
                            if (p.referenciaTipo == 'Trabajo' &&
                                p.referenciaId != null) {
                              // Buscar el trabajo por ID usando where para obtener el primero
                              final matchingJobs = trabajosVM.trabajos
                                  .where((j) => j.id == p.referenciaId)
                                  .toList();
                              final job = matchingJobs.isNotEmpty
                                  ? matchingJobs.first
                                  : null;
                              if (job != null) {
                                refText = '${t.jobPrefix}${job.titulo}';
                              } else {
                                refText = '${t.jobIdLabel} ${p.referenciaId}';
                              }
                            } else if (p.referenciaTipo == 'Gasto' &&
                                p.referenciaId != null) {
                              // Buscar el gasto por ID de manera similar.
                              final matchingGastos = gastosVM.gastos
                                  .where((g) => g.id == p.referenciaId)
                                  .toList();
                              final gasto = matchingGastos.isNotEmpty
                                  ? matchingGastos.first
                                  : null;
                              if (gasto != null) {
                                refText =
                                    '${t.expensePrefix}\$${gasto.monto.toStringAsFixed(2)}';
                              } else {
                                refText =
                                    '${t.expenseIdLabel} ${p.referenciaId}';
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
                                  Text(
                                    '${t.reportedByPrefix}${p.reporterName} (${p.reporterRole})',
                                    style: const TextStyle(
                                      fontStyle: FontStyle.italic,
                                      fontSize: 12,
                                    ),
                                  ),
                                  // Mostrar la referencia asociada, si existe
                                  if (p.referenciaTipo != 'Otro')
                                    Text(
                                      '${t.referencePrefix}$refText',
                                      style: const TextStyle(
                                        color: Colors.black87,
                                        fontSize: 12,
                                      ),
                                    ),
                                  if (p.address != null &&
                                      p.address!.isNotEmpty)
                                    Text(
                                      '${t.addressPrefix}${p.address!}',
                                      style: const TextStyle(
                                        color: Colors.black54,
                                      ),
                                    ),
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
                    child: Text(t.closeButton),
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
      final List<Problema> myProblems = problemasVM.problemas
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

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) {
          return StatefulBuilder(
            builder: (context, setStateModal) {
              return AlertDialog(
                title: Text(t.myReportedProblemsTitle),
                content: SizedBox(
                  width: double.maxFinite,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (myProblems.isEmpty)
                        Padding(
                          padding: EdgeInsets.only(bottom: 16.0),
                          child: Text(t.noReportedProblemsMessage),
                        )
                      else
                        Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: myProblems.length,
                            itemBuilder: (context, index) {
                              final p = myProblems[index];
                              return ListTile(
                                title: Text(p.title),
                                subtitle: Text(
                                  '${p.details}\n${t.filterByStatusLabel}: ${p.resuelto ? "Resuelto" : t.pendingStatus}',
                                ),
                                isThreeLine: true,
                              );
                            },
                          ),
                        ),
                      const Divider(),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.add_alert),
                        label: Text(t.reportNewProblemTitle),
                        onPressed: () {
                          // Cerrar el diálogo actual y abrir el formulario de reporte
                          Navigator.of(context).pop();
                          _showReportProblemDialog(
                            context,
                            trabajos,
                            gastos,
                            defaultTipo,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(t.closeButton),
                  ),
                ],
              );
            },
          );
        },
      );
    }
  }

  /// Muestra el diálogo para reportar un nuevo problema.  Este método
  /// también es redundante tras la refactorización pero se mantiene
  /// para evitar errores de compilación si existen referencias
  /// residuales.
  void _showReportProblemDialog(
    BuildContext context,
    List<Trabajo> trabajos,
    List<Gasto> gastos,
    String defaultTipo,
  ) {
    final t = AppLocalizations.of(context)!;
    final titleController = TextEditingController();
    final detailsController = TextEditingController();
    final addressController = TextEditingController();
    String selectedTipo = defaultTipo;
    String? selectedRefId;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(t.reportProblemTitle),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: t.problemTitleLabel,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: detailsController,
                      decoration: InputDecoration(
                        labelText: t.problemDetailsLabel,
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: addressController,
                      decoration: InputDecoration(
                        labelText: t.problemAddressLabel,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedTipo,
                      decoration: InputDecoration(
                        labelText: t.referenceTypeLabel,
                        border: OutlineInputBorder(),
                      ),
                      items: ['Trabajo', 'Gasto', 'Otro']
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(
                                type == 'Trabajo'
                                    ? t.jobLabel
                                    : type == 'Gasto'
                                    ? t.expenseLabel
                                    : t.otherType,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setStateDialog(() {
                            selectedTipo = val;
                            selectedRefId = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    if (selectedTipo == 'Trabajo')
                      DropdownButtonFormField<String>(
                        value: selectedRefId,
                        decoration: InputDecoration(
                          labelText: t.selectJobLabel,
                          border: OutlineInputBorder(),
                        ),
                        items: trabajos.map((job) {
                          return DropdownMenuItem(
                            value: job.id,
                            child: Text(
                              job.titulo.length > 30
                                  ? '${job.titulo.substring(0, 30)}...'
                                  : job.titulo,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setStateDialog(() {
                            selectedRefId = val;
                          });
                        },
                      ),
                    if (selectedTipo == 'Gasto')
                      DropdownButtonFormField<String>(
                        value: selectedRefId,
                        decoration: InputDecoration(
                          labelText: t.selectExpenseLabel,
                          border: OutlineInputBorder(),
                        ),
                        items: gastos.map((g) {
                          return DropdownMenuItem(
                            value: g.id,
                            child: Text(
                              '${g.descripcion} (\$${g.monto.toStringAsFixed(2)})',
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setStateDialog(() {
                            selectedRefId = val;
                          });
                        },
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(t.cancelButton),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (titleController.text.isEmpty ||
                        detailsController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(t.fillTitleAndDetailsError)),
                      );
                      return;
                    }
                    if ((selectedTipo == 'Trabajo' ||
                            selectedTipo == 'Gasto') &&
                        selectedRefId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(t.selectReferenceError(selectedTipo)),
                        ),
                      );
                      return;
                    }

                    final nuevoProblema = Problema(
                      id: '', // Se genera en repositorio
                      title: titleController.text.trim(),
                      details: detailsController.text.trim(),
                      resuelto: false,
                      ignorado: false,
                      fechaCreacion: DateTime.now(),
                      reporterName: widget.userName,
                      reporterRole: widget.role,
                      referenciaTipo: selectedTipo,
                      referenciaId: selectedRefId,
                      address: addressController.text.trim(),
                      empresaId: widget.empresaId,
                    );

                    final problemasVM = context.read<ProblemasViewModel>();
                    await problemasVM.agregar(nuevoProblema);

                    if (context.mounted) {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(t.problemReportedSuccess)),
                      );
                    }
                  },
                  child: Text(t.saveButton),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _JobListItem extends StatelessWidget {
  const _JobListItem({
    required this.job,
    required this.role,
    required this.onTap,
  });

  final Trabajo job;
  final String role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    // Determine if the user can see the cost (Admins and Finance)
    final bool showCost = role != 'PERF_TEC' && job.costo > 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade100,
          child: const Icon(Icons.work, color: Colors.blue),
        ),
        title: Text(
          job.titulo,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (job.descripcion.isNotEmpty)
              Text(
                job.descripcion,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            if (job.cliente.isNotEmpty)
              Text(
                '${t.clientLabel}: ${job.cliente}',
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            if (showCost)
              Text(
                '${t.pricePrefix}\$${job.costo.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
