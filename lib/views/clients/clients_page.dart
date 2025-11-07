import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/models/cliente.dart';
import 'package:anubis_gpt_logo/views/clients/client_edit_page.dart';
import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/widgets/mini_map.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
// Importar viewmodel y modelo de problemas para mostrar desde el
// icono de notificaciones.
import 'package:anubis_gpt_logo/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:anubis_gpt_logo/models/problem.dart';
import 'package:anubis_gpt_logo/models/job.dart';
// Importar viewmodels para trabajos y gastos para asociar problemas a
// entidades específicas (trabajos o gastos) desde esta página.
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/gastos_viewmodel.dart';
// Importar la página de problemas para navegar desde el icono
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';

/// Page to display and manage clients.  This implementation uses
/// [ClientesController] to store data in memory.  Users can
/// search, view details, edit and add new clients.  When
/// connected to a backend, this controller can be replaced with
/// one that persists data to Firestore or another service.
class ClientsPage extends StatefulWidget {
  const ClientsPage({
    super.key,
    required this.userName,
    required this.role,
  });
  final String userName;
  final String role;

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  final TextEditingController _searchController = TextEditingController();

  /// Abre un diálogo permitiendo seleccionar trabajos existentes
  /// para asignarlos al cliente especificado.  Los trabajos se
  /// cargan desde el [TrabajosViewModel].  Al confirmar la
  /// selección se actualiza la lista de clientes asignados de cada
  /// trabajo y se guarda mediante el ViewModel.
  void _assignJobs(Cliente client) async {
    final trabajosVM = context.read<TrabajosViewModel>();
    final trabajos = List<Trabajo>.from(trabajosVM.trabajos);
    // Conjunto temporal para almacenar los IDs seleccionados
    final tempSelected = <String>{};
    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text('Asignar trabajos a ${client.nombre}'),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final t in trabajos)
                      CheckboxListTile(
                        title: Text(t.titulo),
                        subtitle: Text(
                            'Clientes asignados: ${t.clientesAsignados.isEmpty ? t.cliente : t.clientesAsignados.join(', ')}'),
                        value: tempSelected.contains(t.id),
                        onChanged: (checked) {
                          setStateDialog(() {
                            if (checked == true) {
                              tempSelected.add(t.id);
                            } else {
                              tempSelected.remove(t.id);
                            }
                          });
                        },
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
                    // Capturar dependencias antes de operaciones asincrónicas para evitar
                    // usar BuildContext luego de un await.
                    final navigator = Navigator.of(context);
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    for (final id in tempSelected) {
                      final idx = trabajos.indexWhere((j) => j.id == id);
                      if (idx == -1) continue;
                      final trabajo = trabajos[idx];
                      final nuevosClientes = List<String>.from(trabajo.clientesAsignados);
                      if (!nuevosClientes.contains(client.nombre)) {
                        nuevosClientes.add(client.nombre);
                      }
                      final actualizado = Trabajo(
                        id: trabajo.id,
                        titulo: trabajo.titulo,
                        cliente: trabajo.cliente,
                        fechaInicio: trabajo.fechaInicio,
                        fechaFin: trabajo.fechaFin,
                        estado: trabajo.estado,
                        descripcion: trabajo.descripcion,
                        ubicacion: trabajo.ubicacion,
                        latitud: trabajo.latitud,
                        longitud: trabajo.longitud,
                        costo: trabajo.costo,
                        empleadosAsignados: trabajo.empleadosAsignados,
                        clientesAsignados: nuevosClientes,
                      );
                      await trabajosVM.actualizar(actualizado);
                    }
                    // Una vez actualizados los trabajos, cerrar el diálogo y refrescar datos
                    navigator.pop();
                    await trabajosVM.cargarTrabajos();
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(content: Text('Trabajos asignados correctamente.')),
                    );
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

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    final viewModel = context.read<ClientesViewModel>();
    viewModel.buscar(query);
  }

  /// Muestra un cuadro de diálogo para ver y reportar problemas
  /// utilizando el icono de notificaciones.  Se ajusta a las
  /// capacidades del rol: los administradores ven todos los
  /// problemas pendientes y pueden resolver o ignorar; otros
  /// usuarios ven sus propios problemas y pueden reportar nuevos.
  // Este método ya no se invoca tras refactorizar la navegación de problemas.
  // ignore: unused_element
  void _openProblemsDialog() {
    final problemasVM = context.read<ProblemasViewModel>();
    if (widget.role == 'PERF_ADMIN') {
      // ignore: unused_local_variable
      final rootContext = context;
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
                                  if (p.address != null && p.address!.isNotEmpty)
                                    Text('Dirección: ${p.address!}',
                                        style: const TextStyle(color: Colors.black54)),
                                  // Las acciones de ignorar y resolver se
                                  // han eliminado para que el administrador sólo
                                  // visualice los problemas.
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
      // Para roles de técnico o finanzas: mostrar problemas del usuario y
      // permitir reportar uno nuevo.  El tipo de referencia se define
      // automáticamente según el rol: 'Trabajo' para técnicos,
      // 'Gasto' para finanzas y 'Otro' para otros roles.
      final List<Problem> myProblems = problemasVM.problemas
          .where((p) => p.reporterName == widget.userName)
          .toList();
      // Cargar trabajos y gastos disponibles para crear referencias
      final trabajos = context.read<TrabajosViewModel>().trabajos;
      final gastos = context.read<GastosViewModel>().gastos;
      // Determinar el tipo de referencia por defecto según el rol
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
              // Construye la lista de opciones para el desplegable de referencia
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
              // Construir texto de referencia para cada problema existente
              String buildRefText(Problem p) {
                String ref = 'Tipo: ${p.referenciaTipo}';
                if (p.referenciaTipo == 'Trabajo' && p.referenciaId != null) {
                  final matchingJobs = trabajos
                      .where((j) => j.id == p.referenciaId)
                      .toList();
                  final job = matchingJobs.isNotEmpty ? matchingJobs.first : null;
                  return job != null ? 'Trabajo: ${job.titulo}' : 'Trabajo id ${p.referenciaId}';
                } else if (p.referenciaTipo == 'Gasto' && p.referenciaId != null) {
                  final matchingGastos = gastos
                      .where((g) => g.id == p.referenciaId)
                      .toList();
                  final gasto = matchingGastos.isNotEmpty ? matchingGastos.first : null;
                  return gasto != null
                      ? 'Gasto: \$${gasto.monto.toStringAsFixed(2)}'
                      : 'Gasto id ${p.referenciaId}';
                }
                return ref;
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
                              final refText = buildRefText(p);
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
                      // Mostrar el tipo de referencia predefinido.  El tipo se
                      // determina automáticamente por el rol (por ejemplo,
                      // 'Trabajo' para técnicos, 'Gasto' para finanzas).  No
                      // se permite cambiarlo manualmente.
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Tipo de referencia: $selectedTipo',
                            style: Theme.of(context).textTheme.bodyMedium),
                      ),
                      const SizedBox(height: 8),
                      // Desplegable para seleccionar la entidad asociada
                      // (trabajo o gasto) sólo si el tipo no es 'Otro'.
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
                        // Actualizar la lista local y limpiar campos sin cerrar el diálogo
                        setStateDialog(() {
                          myProblems.add(nuevo);
                          titleController.clear();
                          detailsController.clear();
                          addressController.clear();
                          imageController.clear();
                          // Restablecer el tipo al valor predeterminado
                          selectedTipo = defaultTipo;
                          selectedRefId = null;
                        });
                        // No se muestra SnackBar dentro del diálogo.  El
                        // nuevo problema aparecerá en la lista inmediatamente.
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

  String _initials() {
    final parts = widget.userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    // Evitar concatenación con + en cadenas: usar interpolación.
    return ('${parts.first[0]}${parts.last[0]}').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ClientesViewModel>();
    final clients = viewModel.clientes;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clientes'),
        actions: [
          // Icono de notificaciones para ver y reportar problemas.
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              // Navegar a la página de problemas en lugar de usar el diálogo local.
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
                backgroundColor: Colors.blue,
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
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Buscar cliente',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                // Añadimos un padding inferior para evitar que el botón flotante
                // (FloatingActionButton) se superponga al último elemento de la lista.
                padding: const EdgeInsets.only(bottom: 80),
                itemCount: clients.length,
                itemBuilder: (context, index) {
                  final client = clients[index];
                  return _ClientAccordion(
                    client: client,
                    onEdit: () async {
                      // Capturar el ViewModel antes de navegar
                      final clientesVM = context.read<ClientesViewModel>();
                      // Navegar a la página de edición y recargar al regresar.
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ClientEditPage(
                            client: client,
                          ),
                        ),
                      );
                      // Recargar la lista con el ViewModel capturado
                      await clientesVM.cargarClientes();
                    },
                    onDelete: () async {
                      // Capturar el ViewModel al inicio
                      final clientesVM = context.read<ClientesViewModel>();
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Eliminar cliente'),
                          content: const Text(
                              '¿Está seguro de que desea eliminar este cliente?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('Cancelar'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text('Eliminar'),
                            ),
                          ],
                        ),
                      );
                      if (confirm ?? false) {
                        await clientesVM.eliminar(client.id);
                      }
                    },
                    onAssign: () => _assignJobs(client),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // Capturar el ViewModel antes de navegar
          final clientesVM = context.read<ClientesViewModel>();
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const ClientEditPage(client: null),
            ),
          );
          // Recargar la lista después de agregar usando el ViewModel capturado
          await clientesVM.cargarClientes();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

/// Accordion widget used to display a client with expandable details.
/// When collapsed the card shows the client's name, contact person and
/// status chip.  Tapping the tile expands it to reveal additional
/// information and actions including a mini map (if coordinates are
/// available), edit and delete buttons.
class _ClientAccordion extends StatelessWidget {
  const _ClientAccordion({
    required this.client,
    required this.onEdit,
    required this.onDelete,
    this.onAssign,
  });
  final Cliente client;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onAssign;


  @override
  Widget build(BuildContext context) {
    return Card(
      child: Theme(
        // Remove default splash color for expansion tile
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16))),
          title: Text(
            client.nombre,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Row(
              children: [
                // Display only the contact person.  The active/inactive
                // status is not shown to declutter the UI.  Clients are
                // soft deleted by marking them inactive when removed.
                Text(
                  'Contacto: ${client.personaContacto}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Colors.black54),
                ),
              ],
            ),
          ),
          childrenPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            _InfoRow(
                icon: Icons.business,
                label: 'Razón social',
                value: client.razonSocial),
            _InfoRow(
                icon: Icons.email,
                label: 'Correo',
                value: client.correo),
            _InfoRow(
                icon: Icons.phone,
                label: 'Teléfono',
                value: client.telefono),
            _InfoRow(
                icon: Icons.location_on,
                label: 'Dirección',
                value: client.direccion),
            const SizedBox(height: 12),
            if (client.lat != null && client.lng != null) ...[
              const Text('Ubicación',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              MiniMap(
                lat: client.lat!,
                lng: client.lng!,
                width: 900,
                height: 320,
              ),
              const SizedBox(height: 16),
            ],
            // Utilizar Wrap para que los botones se distribuyan en varias
            // líneas si es necesario y no se monten sobre otros
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit),
                  label: const Text('Editar'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text('Eliminar'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
                if (onAssign != null)
                  ElevatedButton.icon(
                    onPressed: onAssign,
                    icon: const Icon(Icons.assignment_add),
                    label: const Text('Asignar trabajos'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon,
              size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: text,
                children: [
                  TextSpan(
                    text: '$label\n',
                    style: text?.copyWith(
                      color: Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: value,
                    style:
                        text?.copyWith(color: Colors.black54, height: 1.3),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}