import 'package:flutter/material.dart';

import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/views/jobs/job_form_page.dart';
import 'package:anubis_gpt_logo/views/jobs/job_detail_page.dart';

import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/views/jobs/job_form_page.dart';

import 'package:dropdown_search/dropdown_search.dart';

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
  final TextEditingController _searchController = TextEditingController();

  // ----------------- CAMPOS DE FILTRO -----------------
  String _filtroEstado = 'Todos';
  String _filtroCliente = 'Todos';
  String _filtroTecnico = 'Todos';
  bool _filtrosAbiertos = false;
  // ----------------------------------------------------

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);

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
    final query = _searchController.text.trim().toLowerCase();
    context.read<TrabajosViewModel>().buscar(query);
  }

  String _initials() {
    final parts = widget.userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return ('${parts.first[0]}${parts.last[0]}').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis trabajos'),
          actions: [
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
              // BUSCAR POR TÍTULO
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  labelText: 'Buscar trabajo',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),

              // ---------------- ACORDEÓN DE FILTROS ----------------
              Consumer<TrabajosViewModel>(
                builder: (context, viewModel, child) {
                  final todos = viewModel.trabajos;

                  // Conjuntos únicos para las opciones
                  final estados = <String>{};
                  final clientes = <String>{};
                  final tecnicos = <String>{};

                  for (final t in todos) {
                    if (t.estado.isNotEmpty) estados.add(t.estado);
                    if (t.cliente.isNotEmpty) clientes.add(t.cliente);
                    for (final emp in t.empleadosAsignados) {
                      if (emp.isNotEmpty) tecnicos.add(emp);
                    }
                  }

                  final estadosOpc = ['Todos', ...estados.toList()..sort()];
                  final clientesOpc = ['Todos', ...clientes.toList()..sort()];
                  final tecnicosOpc = ['Todos', ...tecnicos.toList()..sort()];

                  return ExpansionTile(
                    title: const Text('Filtros'),
                    initiallyExpanded: _filtrosAbiertos,
                    onExpansionChanged: (value) {
                      setState(() => _filtrosAbiertos = value);
                    },
                    childrenPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    children: [
                      // -------- ESTADO (DropdownSearch simple) --------
                      DropdownSearch<String>(
                        items: (String filter, LoadProps? loadProps) =>
                            estadosOpc,
                        selectedItem: _filtroEstado == 'Todos'
                            ? null
                            : _filtroEstado,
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
                            _filtroEstado = value ?? 'Todos';
                          });
                        },
                      ),
                      const SizedBox(height: 12),

                      // -------- CLIENTE (DropdownSearch simple) --------
                      DropdownSearch<String>(
                        items: (String filter, LoadProps? loadProps) =>
                            clientesOpc,
                        selectedItem: _filtroCliente == 'Todos'
                            ? null
                            : _filtroCliente,
                        decoratorProps: const DropDownDecoratorProps(
                          decoration: InputDecoration(
                            labelText: 'Cliente',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        popupProps: const PopupProps.menu(showSearchBox: true),
                        onChanged: (String? value) {
                          setState(() {
                            _filtroCliente = value ?? 'Todos';
                          });
                        },
                      ),
                      const SizedBox(height: 12),

                      // -------- TÉCNICO (DropdownSearch simple) --------
                      DropdownSearch<String>(
                        items: (String filter, LoadProps? loadProps) =>
                            tecnicosOpc,
                        selectedItem: _filtroTecnico == 'Todos'
                            ? null
                            : _filtroTecnico,
                        decoratorProps: const DropDownDecoratorProps(
                          decoration: InputDecoration(
                            labelText: 'Técnico',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        popupProps: const PopupProps.menu(showSearchBox: true),
                        onChanged: (String? value) {
                          setState(() {
                            _filtroTecnico = value ?? 'Todos';
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                  );
                },
              ),

              // -----------------------------------------------------
              const SizedBox(height: 8),
              Expanded(
                child: Consumer<TrabajosViewModel>(
                  builder: (context, viewModel, child) {
                    final allJobs = viewModel.trabajos;

                    // 1. Filtrar por rol (técnico ve solo los suyos)
                    Iterable<Trabajo> trabajosBase = allJobs;
                    if (widget.role == 'PERF_TEC') {
                      trabajosBase = trabajosBase.where(
                        (t) => t.empleadosAsignados.contains(widget.userName),
                      );
                    }

                    // 2. Aplicar filtros de estado, cliente, técnico
                    final filteredJobs = trabajosBase.where((t) {
                      if (_filtroEstado != 'Todos' &&
                          t.estado != _filtroEstado) {
                        return false;
                      }
                      if (_filtroCliente != 'Todos' &&
                          t.cliente != _filtroCliente) {
                        return false;
                      }
                      if (_filtroTecnico != 'Todos' &&
                          !t.empleadosAsignados.contains(_filtroTecnico)) {
                        return false;
                      }
                      return true;
                    }).toList();

                    return ListView.builder(
                      itemCount: filteredJobs.length,
                      itemBuilder: (context, index) {
                        final trabajo = filteredJobs[index];
                        return _JobCardOrAccordion(
                          trabajo: trabajo,
                          role: widget.role,
                          onTap: () async {
                            final trabajosVM = context
                                .read<TrabajosViewModel>();

                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => JobDetailPage(
                                  job: trabajo,
                                  role: widget.role,
                                  userName: widget.userName,
                                ),
                              ),
                            );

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

                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => JobFormPage(job: null, role: widget.role),
                    ),
                  );

                  await trabajosVM.cargarTrabajos();
                },
                child: const Icon(Icons.add),
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// TARJETA / ACORDEÓN DEL TRABAJO
//  - PERF_TEC  -> tarjeta clickeable con descripción
//  - otros     -> acordeón con botón "Ver detalle"
// ---------------------------------------------------------------------
class _JobCardOrAccordion extends StatelessWidget {
  const _JobCardOrAccordion({
    required this.trabajo,
    required this.role,
    required this.onTap,
  });

  final Trabajo trabajo;
  final String role;
  final VoidCallback onTap;

  Color _statusColor(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    switch (trabajo.estado) {
      case 'Pendiente':
        return scheme.error;
      case 'En Progreso':
        return scheme.primary;
      case 'Completo':
        return Colors.green;
      case 'Cancelado':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(context);
    // Determinar si el usuario puede ver información extra (costo) y
    // editar el trabajo.  Los técnicos únicamente ven una tarjeta
    // simple, mientras que administradores/finanzas ven el costo y
    // disponen de un botón de edición.
    final bool isTecnico = role == 'PERF_TEC';
    final bool canEdit = role != 'PERF_TEC';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Título y estado
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trabajo.titulo,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                trabajo.estado,
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            if (canEdit && trabajo.costo > 0)
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Text(
                                  '\$${trabajo.costo.toStringAsFixed(2)}',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Colors.black87,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (canEdit)
                    IconButton(
                      icon: const Icon(Icons.edit),
                      tooltip: 'Editar trabajo',
                      onPressed: () async {
                        // Navegar al formulario de edición.  Capturamos
                        // el view model para recargar al volver.
                        final trabajosVM = context.read<TrabajosViewModel>();
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                JobFormPage(job: trabajo, role: role),
                          ),
                        );
                        await trabajosVM.cargarTrabajos();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Cliente: ${trabajo.cliente}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.black54),
              ),
              const SizedBox(height: 2),
              Text(
                'Fechas: ${trabajo.rangoFechas}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.black54),
              ),
              const SizedBox(height: 4),
              if (trabajo.descripcion.isNotEmpty)
                Text(
                  'Descripción: ${trabajo.descripcion}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.black87),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
