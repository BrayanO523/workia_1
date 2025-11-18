import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:anubis_gpt_logo/models/cliente.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:anubis_gpt_logo/models/trabajo_asignado.dart';
import 'package:anubis_gpt_logo/models/usuario.dart';

import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';

import 'package:anubis_gpt_logo/views/clients/client_edit_page.dart';
import 'package:anubis_gpt_logo/views/jobs/job_activities_page.dart';

// Mini mapa
import 'package:anubis_gpt_logo/widgets/mini_map.dart';

/// Vista detallada de un cliente con pestañas para mostrar la
/// información general y los trabajos asignados.
class ClientTabsPage extends StatefulWidget {
  const ClientTabsPage({
    super.key,
    required this.client,
    required this.userId,
    required this.empresaId,
    required this.role,
  });

  final Cliente client;
  final String userId;
  final String empresaId;
  final String role;

  @override
  State<ClientTabsPage> createState() => _ClientTabsPageState();
}

class _ClientTabsPageState extends State<ClientTabsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Cliente _currentClient;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _currentClient = widget.client;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TrabajosAsignadosViewModel>().cargarTrabajosAsignados();
      context.read<TrabajosViewModel>().cargarTrabajos();
      context.read<UsuariosViewModel>().cargarUsuarios();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentClient.nombre),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Info'),
            Tab(text: 'Trabajos'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildInfoTab(), _buildJobsTab()],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB INFO
  // ---------------------------------------------------------------------------

  Widget _buildInfoTab() {
    final cliente = _currentClient;
    final theme = Theme.of(context);

    final hasCoords =
        cliente.lat != null &&
        cliente.lng != null &&
        (cliente.lat != 0 || cliente.lng != 0);

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Mapa arriba
            if (hasCoords) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: MiniMap(lat: cliente.lat!, lng: cliente.lng!),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(
                      'https://www.google.com/maps/search/?api=1&query=${cliente.lat},${cliente.lng}',
                    );
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                  icon: const Icon(Icons.map),
                  label: const Text('Abrir en Google Maps'),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Tarjeta de información con el MISMO estilo que la tarjeta de trabajos
            Card(
              color: Colors.indigo.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Nombre', cliente.nombre),
                    const SizedBox(height: 12),
                    _buildInfoRow('Razón social', cliente.razonSocial),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      'Persona de contacto',
                      cliente.personaContacto,
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow('Correo', cliente.correo),
                    const SizedBox(height: 12),
                    _buildInfoRow('Teléfono', cliente.telefono),
                    const SizedBox(height: 12),
                    _buildInfoRow('Dirección', cliente.direccion),
                    const SizedBox(height: 16),

                    // Botones tipo icono alineados a la derecha (como en tarjeta de trabajos)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          tooltip: 'Editar',
                          icon: const Icon(Icons.edit),
                          onPressed: _editClient,
                        ),
                        IconButton(
                          tooltip: 'Eliminar',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: _deleteClient,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String? value) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          (value == null || value.isEmpty) ? '-' : value,
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.black87),
        ),
      ],
    );
  }

  Future<void> _editClient() async {
    final clientesVM = context.read<ClientesViewModel>();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ClientEditPage(
          client: _currentClient,
          userId: widget.userId,
          empresaId: widget.empresaId,
        ),
      ),
    );
    await clientesVM.cargarClientes();
    final updated = clientesVM.clientes.firstWhere(
      (c) => c.id == _currentClient.id,
      orElse: () => _currentClient,
    );
    setState(() {
      _currentClient = updated;
    });
  }

  Future<void> _deleteClient() async {
    final clientesVM = context.read<ClientesViewModel>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar cliente'),
        content: const Text('¿Está seguro de que desea eliminar este cliente?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm ?? false) {
      await clientesVM.eliminar(_currentClient.id);
      if (!context.mounted) return;
      Navigator.of(context).pop();
    }
  }

  // ---------------------------------------------------------------------------
  // TAB TRABAJOS (igual que lo tenías, sólo armonizado con el estilo)
  // ---------------------------------------------------------------------------

  Widget _buildJobsTab() {
    return Consumer<TrabajosAsignadosViewModel>(
      builder: (context, asignadosVM, _) {
        final trabajosVM = context.read<TrabajosViewModel>();
        final lista = asignadosVM.trabajos
            .where((a) => a.clienteId == _currentClient.id)
            .toList();

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton.icon(
                onPressed: _showAssignJobDialog,
                icon: const Icon(Icons.add),
                label: const Text('Nuevo trabajo asignado'),
              ),
              const SizedBox(height: 16),
              if (lista.isEmpty)
                const Text('No hay trabajos asignados a este cliente.'),
              if (lista.isNotEmpty)
                Expanded(
                  child: ListView.builder(
                    itemCount: lista.length,
                    itemBuilder: (context, index) {
                      final a = lista[index];
                      final trabajo = trabajosVM.trabajos.firstWhere(
                        (t) => t.id == a.trabajoId,
                        orElse: () => Trabajo(
                          id: a.trabajoId,
                          titulo: a.trabajoId,
                          cliente: '',
                          clienteId: '',
                          fechaInicio: a.fechaInicio,
                          fechaFin: a.fechaFin,
                          estado: a.estado,
                          descripcion: '',
                          costo: 0,
                          empleadosAsignados: const [],
                          clientesAsignados: const [],
                          esCiclico: a.esCiclico,
                          frecuenciaCiclico: a.frecuenciaCiclico,
                          proximaFecha: a.proximaFecha,
                          empresaId: a.empresaId,
                        ),
                      );

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        color: Colors.indigo.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                trabajo.titulo,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text('Estado: ${a.estado}'),
                              Text('Inicio: ${_formatDate(a.fechaInicio)}'),
                              Text('Fin: ${_formatDate(a.fechaFin)}'),
                              if (a.proximaFecha != null)
                                Text(
                                  'Próxima: ${_formatDate(a.proximaFecha!)}',
                                ),
                              Text(
                                'Técnicos: ${a.tecnicosAsignados.join(', ')}',
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit),
                                    tooltip: 'Editar',
                                    onPressed: () {
                                      _showEditAssignmentDialog(a);
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.list_alt),
                                    tooltip: 'Ver actividades',
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => JobActivitiesPage(
                                            asignacion: a,
                                            tituloTrabajo: trabajo.titulo,
                                            role: widget.role,
                                            userId: widget.userId,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // DIALOGOS PARA NUEVA ASIGNACIÓN Y EDICIÓN (igual que tenías)
  // ---------------------------------------------------------------------------

  void _showAssignJobDialog() async {
    final trabajosVM = context.read<TrabajosViewModel>();
    final usuariosVM = context.read<UsuariosViewModel>();
    List<Trabajo> trabajos = List<Trabajo>.from(trabajosVM.trabajos);
    trabajos = trabajos
        .where((t) => t.empresaId.isEmpty || t.empresaId == widget.empresaId)
        .toList();
    final tecnicos = usuariosVM.usuarios
        .where(
          (u) => u.perfilId == 'PERF_TEC' && (u.idEmpresa == widget.empresaId),
        )
        .toList();

    Trabajo? selectedTrabajo;
    DateTime? startDate;
    DateTime? endDate;
    final selectedTechnicians = <String>{};
    final priceController = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Asignar nuevo trabajo'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<Trabajo>(
                      decoration: const InputDecoration(
                        labelText: 'Trabajo',
                        border: OutlineInputBorder(),
                      ),
                      value: selectedTrabajo,
                      items: trabajos
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.titulo),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setStateDialog(() => selectedTrabajo = value);
                        if (value != null) {
                          priceController.text = value.costo.toString();
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () async {
                        final now = DateTime.now();
                        final initialDateRange = DateTimeRange(
                          start: now,
                          end: now.add(const Duration(days: 1)),
                        );
                        final picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(now.year - 1),
                          lastDate: DateTime(now.year + 3),
                          initialDateRange: startDate != null && endDate != null
                              ? DateTimeRange(start: startDate!, end: endDate!)
                              : initialDateRange,
                        );
                        if (picked != null) {
                          setStateDialog(() {
                            startDate = picked.start;
                            endDate = picked.end;
                          });
                        }
                      },
                      child: Text(
                        startDate != null && endDate != null
                            ? 'Rango: ${_formatDate(startDate!)} - ${_formatDate(endDate!)}'
                            : 'Seleccionar rango de fechas',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Precio final',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Técnicos asignados',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 150,
                      width: double.maxFinite,
                      child: ListView(
                        children: [
                          for (final tech in tecnicos)
                            CheckboxListTile(
                              title: Text(tech.nombre),
                              value: selectedTechnicians.contains(tech.id),
                              onChanged: (checked) {
                                setStateDialog(() {
                                  if (checked == true) {
                                    selectedTechnicians.add(tech.id);
                                  } else {
                                    selectedTechnicians.remove(tech.id);
                                  }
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
                  onPressed: () async {
                    if (selectedTrabajo == null ||
                        startDate == null ||
                        endDate == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Seleccione un trabajo y un rango de fechas',
                          ),
                        ),
                      );
                      return;
                    }

                    double precio = selectedTrabajo!.costo;
                    final txt = priceController.text.trim();
                    if (txt.isNotEmpty) {
                      final parsed = double.tryParse(txt);
                      if (parsed != null) precio = parsed;
                    }

                    final inicio = DateTime(
                      startDate!.year,
                      startDate!.month,
                      startDate!.day,
                      12,
                    );
                    final fin = DateTime(
                      endDate!.year,
                      endDate!.month,
                      endDate!.day,
                      12,
                    );

                    DateTime? proxima;
                    if (selectedTrabajo!.esCiclico) {
                      switch (selectedTrabajo!.frecuenciaCiclico) {
                        case 'mensual':
                          proxima = DateTime(
                            fin.year,
                            fin.month + 1,
                            fin.day,
                            12,
                          );
                          break;
                        case 'trimestral':
                          proxima = DateTime(
                            fin.year,
                            fin.month + 3,
                            fin.day,
                            12,
                          );
                          break;
                        case 'anual':
                          proxima = DateTime(
                            fin.year + 1,
                            fin.month,
                            fin.day,
                            12,
                          );
                          break;
                        default:
                          proxima = DateTime(
                            fin.year,
                            fin.month + 1,
                            fin.day,
                            12,
                          );
                      }
                    }

                    final asignadosVM = context
                        .read<TrabajosAsignadosViewModel>();
                    final nuevo = TrabajoAsignado(
                      id: '',
                      clienteId: _currentClient.id,
                      trabajoId: selectedTrabajo!.id,
                      tituloTrabajo: selectedTrabajo!.titulo,
                      precioBase: selectedTrabajo!.costo,
                      precioFinal: precio,
                      estado: 'Pendiente',
                      fechaInicio: inicio,
                      fechaFin: fin,
                      proximaFecha: proxima,
                      esCiclico: selectedTrabajo!.esCiclico,
                      frecuenciaCiclico: selectedTrabajo!.frecuenciaCiclico,
                      tecnicosAsignados: selectedTechnicians.toList(),
                      empresaId: widget.empresaId,
                      activo: true,
                      fechaCreacion: DateTime.now(),
                      fechaActualizacion: DateTime.now(),
                      creadoPor: widget.userId,
                      actualizadoPor: widget.userId,
                    );
                    await asignadosVM.agregar(nuevo);
                    await asignadosVM.cargarTrabajosAsignados();
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Trabajo asignado correctamente.'),
                      ),
                    );
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showEditAssignmentDialog(TrabajoAsignado asignacion) async {
    final trabajosVM = context.read<TrabajosViewModel>();
    final usuariosVM = context.read<UsuariosViewModel>();
    List<Trabajo> trabajos = List<Trabajo>.from(trabajosVM.trabajos);
    trabajos = trabajos
        .where((t) => t.empresaId.isEmpty || t.empresaId == widget.empresaId)
        .toList();
    final tecnicos = usuariosVM.usuarios
        .where(
          (u) => u.perfilId == 'PERF_TEC' && (u.idEmpresa == widget.empresaId),
        )
        .toList();

    Trabajo? selectedTrabajo;
    try {
      selectedTrabajo = trabajos.firstWhere(
        (t) => t.id == asignacion.trabajoId,
      );
    } catch (_) {
      selectedTrabajo = null;
    }

    DateTime? startDate = asignacion.fechaInicio;
    DateTime? endDate = asignacion.fechaFin;
    final selectedTechnicians = asignacion.tecnicosAsignados.toSet();
    final priceController = TextEditingController(
      text: asignacion.precioFinal.toString(),
    );

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Editar asignación de trabajo'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<Trabajo>(
                      decoration: const InputDecoration(
                        labelText: 'Trabajo',
                        border: OutlineInputBorder(),
                      ),
                      value: selectedTrabajo,
                      items: trabajos
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.titulo),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setStateDialog(() => selectedTrabajo = value);
                        if (value != null) {
                          priceController.text = value.costo.toString();
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () async {
                        final now = DateTime.now();
                        final initialDateRange = DateTimeRange(
                          start: startDate ?? now,
                          end: endDate ?? now.add(const Duration(days: 1)),
                        );
                        final picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(now.year - 1),
                          lastDate: DateTime(now.year + 3),
                          initialDateRange: initialDateRange,
                        );
                        if (picked != null) {
                          setStateDialog(() {
                            startDate = picked.start;
                            endDate = picked.end;
                          });
                        }
                      },
                      child: Text(
                        startDate != null && endDate != null
                            ? 'Rango: ${_formatDate(startDate!)} - ${_formatDate(endDate!)}'
                            : 'Seleccionar rango de fechas',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Precio final',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Técnicos asignados',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 150,
                      width: double.maxFinite,
                      child: ListView(
                        children: [
                          for (final tech in tecnicos)
                            CheckboxListTile(
                              title: Text(tech.nombre),
                              value: selectedTechnicians.contains(tech.id),
                              onChanged: (checked) {
                                setStateDialog(() {
                                  if (checked == true) {
                                    selectedTechnicians.add(tech.id);
                                  } else {
                                    selectedTechnicians.remove(tech.id);
                                  }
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
                  onPressed: () async {
                    if (selectedTrabajo == null ||
                        startDate == null ||
                        endDate == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Seleccione un trabajo y un rango de fechas',
                          ),
                        ),
                      );
                      return;
                    }

                    double precio = selectedTrabajo!.costo;
                    final txt = priceController.text.trim();
                    if (txt.isNotEmpty) {
                      final parsed = double.tryParse(txt);
                      if (parsed != null) precio = parsed;
                    }

                    final inicio = DateTime(
                      startDate!.year,
                      startDate!.month,
                      startDate!.day,
                      12,
                    );
                    final fin = DateTime(
                      endDate!.year,
                      endDate!.month,
                      endDate!.day,
                      12,
                    );

                    DateTime? proxima;
                    if (selectedTrabajo!.esCiclico) {
                      switch (selectedTrabajo!.frecuenciaCiclico) {
                        case 'mensual':
                          proxima = DateTime(
                            fin.year,
                            fin.month + 1,
                            fin.day,
                            12,
                          );
                          break;
                        case 'trimestral':
                          proxima = DateTime(
                            fin.year,
                            fin.month + 3,
                            fin.day,
                            12,
                          );
                          break;
                        case 'anual':
                          proxima = DateTime(
                            fin.year + 1,
                            fin.month,
                            fin.day,
                            12,
                          );
                          break;
                        default:
                          proxima = DateTime(
                            fin.year,
                            fin.month + 1,
                            fin.day,
                            12,
                          );
                      }
                    }

                    final asignadosVM = context
                        .read<TrabajosAsignadosViewModel>();

                    final actualizado = asignacion.copyWith(
                      trabajoId: selectedTrabajo!.id,
                      tituloTrabajo: selectedTrabajo!.titulo,
                      precioBase: selectedTrabajo!.costo,
                      precioFinal: precio,
                      fechaInicio: inicio,
                      fechaFin: fin,
                      proximaFecha: proxima,
                      esCiclico: selectedTrabajo!.esCiclico,
                      frecuenciaCiclico: selectedTrabajo!.frecuenciaCiclico,
                      tecnicosAsignados: selectedTechnicians.toList(),
                      empresaId: widget.empresaId,
                      actualizadoPor: widget.userId,
                      fechaActualizacion: DateTime.now(),
                    );

                    await asignadosVM.actualizar(actualizado);
                    await asignadosVM.cargarTrabajosAsignados();
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Asignación actualizada correctamente.'),
                      ),
                    );
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
