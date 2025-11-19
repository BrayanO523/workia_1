import 'package:anubis_gpt_logo/models/usuario.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'package:anubis_gpt_logo/models/job.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:anubis_gpt_logo/models/cliente.dart';
import 'package:anubis_gpt_logo/widgets/cliente_mini_map_section.dart';
import 'package:anubis_gpt_logo/views/jobs/job_form_page.dart';

class JobDetailPage extends StatefulWidget {
  const JobDetailPage({
    super.key,
    required this.job,
    required this.role,
    required this.userName,
  });

  final Trabajo job;
  final String role;
  final String userName;

  @override
  State<JobDetailPage> createState() => _JobDetailPageState();
}

class _JobDetailPageState extends State<JobDetailPage> {
  // Texto de búsqueda para filtrar actividades
  String _activitySearch = '';

  /// Identificador del cliente seleccionado para filtrar las actividades.  Si
  /// está vacío se muestran todas las actividades del trabajo sin
  /// filtrar por cliente.
  String _clientFilter = '';

  @override
  void initState() {
    super.initState();
    // Cargar clientes y trabajos asignados para poder mostrar los
    // clientes asignados y filtrar actividades.  Se utiliza una
    // llamada post‑frame para garantizar que el contexto esté
    // disponible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final clientesVM = context.read<ClientesViewModel>();
      final asignadosVM = context.read<TrabajosAsignadosViewModel>();
      clientesVM.cargarClientes();
      asignadosVM.cargarTrabajosAsignados();
      // Cargar usuarios (técnicos) para poder mostrar los nombres en la
      // pestaña de técnicos.  Esto se hace sólo una vez al mostrar
      // el detalle para no recargar datos innecesarios en cada rebuild.
      final usuariosVM = context.read<UsuariosViewModel>();
      if (usuariosVM.usuarios.isEmpty) {
        usuariosVM.cargarUsuarios();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(job.titulo),
          actions: [
            if (widget.role != 'PERF_TEC')
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Editar trabajo',
                onPressed: () async {
                  // Cargar asignaciones antes de editar para
                  // pre‑seleccionar clientes y técnicos.
                  final asignadosVM = context
                      .read<TrabajosAsignadosViewModel>();
                  await asignadosVM.cargarTrabajosAsignados();
                  final trabajosVM = context.read<TrabajosViewModel>();
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => JobFormPage(job: job, role: widget.role),
                    ),
                  );
                  await trabajosVM.cargarTrabajos();
                  // Forzar reconstrucción después de la edición
                  setState(() {});
                },
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Clientes'),
              Tab(text: 'Técnicos'),
              Tab(text: 'Actividades'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Clientes
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _buildClientsTab(),
            ),
            // Técnicos
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _buildTechniciansTab(),
            ),
            // Actividades
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _buildActivitiesTab(),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MAPA DEL TRABAJO (usa latitud / longitud del modelo Trabajo)
  // ---------------------------------------------------------------------------

  // Eliminado _buildMapSection: el detalle de mapa ha sido reemplazado por la sección de clientes asignados.

  // ---------------------------------------------------------------------------
  // LISTA DE ACTIVIDADES
  // ---------------------------------------------------------------------------

  Widget _buildActivitiesList() {
    final jobId = widget.job.id;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('actividades')
          .where('trabajoId', isEqualTo: jobId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(8.0),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text(
              'Aún no hay actividades registradas para este trabajo.',
              style: TextStyle(color: Colors.black54),
            ),
          );
        }

        final docs = snapshot.data!.docs;
        // Determinar el id del usuario actual cuando el rol sea técnico
        // para filtrar las actividades según quien las registró.  Si
        // el view model de usuarios no está disponible o no se
        // encuentra el usuario por nombre, se deja vacío.
        String currentUserId = '';
        if (widget.role == 'PERF_TEC') {
          try {
            final usuariosVM = context.read<UsuariosViewModel>();
            final current = usuariosVM.usuarios.firstWhere(
              (u) => u.nombre == widget.userName,
            );
            currentUserId = current.id;
          } catch (_) {
            currentUserId = '';
          }
        }
        final filteredDocs = docs.where((doc) {
          final data = doc.data();
          final desc = (data['descripcion'] ?? '').toString().toLowerCase();
          final notes = (data['notas'] ?? '').toString().toLowerCase();
          final empleado = (data['empleadoId'] ?? data['tecnicoId'] ?? '')
              .toString()
              .toLowerCase();
          final clienteIdDoc = (data['clienteId'] ?? '').toString();
          // Filtrar por cliente si hay uno seleccionado.  Si
          // _clientFilter no está vacío y el id del cliente de la
          // actividad no coincide se descarta.
          if (_clientFilter.isNotEmpty && clienteIdDoc != _clientFilter) {
            return false;
          }
          // Si el rol es técnico, mostrar solo actividades del
          // propio técnico.  Compara el campo empleadoId o
          // tecnicoId con el id del usuario actual.
          if (widget.role == 'PERF_TEC' && currentUserId.isNotEmpty) {
            final empleadoIdDoc =
                (data['empleadoId'] ?? data['tecnicoId'] ?? '').toString();
            if (empleadoIdDoc != currentUserId) {
              return false;
            }
          }
          if (_activitySearch.isEmpty) return true;
          return desc.contains(_activitySearch) ||
              notes.contains(_activitySearch) ||
              empleado.contains(_activitySearch);
        }).toList();

        filteredDocs.sort((a, b) {
          final tsA = a.data()['fechaActividad'];
          final tsB = b.data()['fechaActividad'];
          DateTime? dA;
          DateTime? dB;
          if (tsA is Timestamp) dA = tsA.toDate();
          if (tsB is Timestamp) dB = tsB.toDate();
          if (dA == null && dB == null) return 0;
          if (dA == null) return 1;
          if (dB == null) return -1;
          return dB.compareTo(dA);
        });

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredDocs.length,
          separatorBuilder: (_, __) => const Divider(height: 12),
          itemBuilder: (context, index) {
            final doc = filteredDocs[index];
            final data = doc.data();
            final descripcion = data['descripcion'] ?? '';
            final notas = data['notas'] ?? '';
            final horas = (data['horasTrabajadas'] ?? 0).toDouble();
            final ts = data['fechaActividad'];
            DateTime? fecha;
            if (ts is Timestamp) {
              fecha = ts.toDate();
            }

            return ListTile(
              title: Text(
                descripcion.toString().trim().isEmpty
                    ? '(Sin descripción)'
                    : descripcion,
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (fecha != null)
                    Text(
                      'Fecha: ${fecha.day}/${fecha.month}/${fecha.year}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  Text(
                    'Horas trabajadas: ${horas.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (notas.toString().trim().isNotEmpty)
                    Text('Notas: $notas', style: const TextStyle(fontSize: 12)),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // FORMULARIO PARA AGREGAR ACTIVIDAD
  // ---------------------------------------------------------------------------

  void _openAddActivityDialog() {
    final descripcionCtrl = TextEditingController();
    final horasCtrl = TextEditingController();
    final notasCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Registrar actividad'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: descripcionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Descripción de la actividad',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: horasCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Horas trabajadas',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notasCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notas (opcional)',
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              child: const Text('Guardar'),
              onPressed: () async {
                final desc = descripcionCtrl.text.trim();
                final notas = notasCtrl.text.trim();
                final horasText = horasCtrl.text.trim();

                double horas = 0;
                if (horasText.isNotEmpty) {
                  horas = double.tryParse(horasText) ?? 0;
                }

                await FirebaseFirestore.instance.collection('actividades').add({
                  'trabajoId': widget.job.id,
                  'descripcion': desc,
                  'notas': notas,
                  'horasTrabajadas': horas,
                  'empleadoId': widget.userName,
                  'fechaActividad': FieldValue.serverTimestamp(),
                });

                if (mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // SECCIÓN DE CLIENTES ASIGNADOS
  // ---------------------------------------------------------------------------

  /// Construye la sección que muestra la lista de clientes asignados al
  /// trabajo.  Utiliza el ViewModel de trabajos asignados para
  /// determinar qué clientes están asociados a este trabajo y el
  /// ViewModel de clientes para obtener los datos completos de
  /// cada cliente.  Al tocar un cliente se despliega un modal con
  /// su información y un mini‑mapa.
  // Pestaña de clientes.  Muestra la lista de clientes asignados al
  // trabajo.  Si el usuario tiene rol de técnico sólo se muestran
  // los clientes de las asignaciones en las que participa ese técnico.
  Widget _buildClientsTab() {
    final asignadosVM = context.watch<TrabajosAsignadosViewModel>();
    final clientesVM = context.watch<ClientesViewModel>();
    final usuariosVM = context.watch<UsuariosViewModel>();
    // Obtener asignaciones asociadas al trabajo (por id, id de asignación o título)
    var asignaciones = asignadosVM.trabajos.where((a) {
      final matchesId = a.trabajoId == widget.job.id || a.id == widget.job.id;
      final matchesTitle = a.tituloTrabajo == widget.job.titulo;
      return matchesId || matchesTitle;
    }).toList();
    // Si el usuario es técnico, filtrar sólo aquellas asignaciones en las
    // que participa.  Se determina el id del usuario a partir de su
    // nombre en el view model de usuarios.
    if (widget.role == 'PERF_TEC') {
      final currentUser = usuariosVM.usuarios.firstWhere(
        (u) => u.nombre == widget.userName,
        orElse: () => Usuario(
          id: '',
          authUid: '',
          nombre: widget.userName,
          email: '',
          idEmpresa: '',
          perfilId: '',
        ),
      );
      final currentUserId = currentUser.id;
      if (currentUserId.isNotEmpty) {
        asignaciones = asignaciones
            .where((a) => a.tecnicosAsignados.contains(currentUserId))
            .toList();
      }
    }
    // Construir el conjunto de identificadores de clientes asignados.
    final Set<String> clientIds = {};
    for (final a in asignaciones) {
      if (a.clienteId.isNotEmpty) clientIds.add(a.clienteId);
    }
    // Incluir el cliente principal y los clientes adicionales en el
    // catálogo del trabajo, cuando existan.
    if (widget.job.clienteId.isNotEmpty) {
      clientIds.add(widget.job.clienteId);
    }
    if (widget.job.cliente.isNotEmpty) {
      clientIds.add(widget.job.cliente);
    }
    for (final c in widget.job.clientesAsignados) {
      if (c.isNotEmpty) clientIds.add(c);
    }
    // Obtener los clientes completos de la lista global.
    final List<Cliente> assignedClients = [];
    for (final id in clientIds) {
      final match = clientesVM.clientes.firstWhere(
        (c) => c.id == id || c.nombre == id,
        orElse: () => Cliente(
          id: id,
          nombre: id,
          razonSocial: '',
          personaContacto: '',
          telefono: '',
          correo: '',
          direccion: '',
        ),
      );
      // Evitar duplicados por posibles coincidencias nombre/id.
      if (assignedClients.every((ac) => ac.id != match.id)) {
        assignedClients.add(match);
      }
    }
    // Ordenar alfabéticamente por nombre para una mejor presentación.
    assignedClients.sort((a, b) => a.nombre.compareTo(b.nombre));
    if (assignedClients.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text('No hay clientes asignados a este trabajo.'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Clientes asignados',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...assignedClients.map((client) {
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.person),
              title: Text(client.nombre),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (client.personaContacto.isNotEmpty)
                    Text(
                      'Contacto: ${client.personaContacto}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  if (client.telefono.isNotEmpty)
                    Text(
                      'Teléfono: ${client.telefono}',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showClientInfoModal(client),
            ),
          );
        }).toList(),
      ],
    );
  }

  /// Muestra un modal inferior con la información detallada del
  /// [client], incluyendo un mini mapa si hay coordenadas
  /// disponibles.  Utiliza el widget [ClienteMiniMapSection] para
  /// mostrar la ubicación y presenta los datos básicos en un
  /// formato legible.
  void _showClientInfoModal(Cliente client) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              top: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  client.nombre,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Razón social: ${client.razonSocial}'),
                const SizedBox(height: 4),
                Text('Persona de contacto: ${client.personaContacto}'),
                const SizedBox(height: 4),
                Text('Correo: ${client.correo}'),
                const SizedBox(height: 4),
                Text('Teléfono: ${client.telefono}'),
                const SizedBox(height: 4),
                Text('Dirección: ${client.direccion}'),
                const SizedBox(height: 16),
                // Mostrar el mini mapa de la ubicación del cliente.
                ClienteMiniMapSection(clienteId: client.id),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // SECCIÓN DE ACTIVIDADES CON FILTROS
  // ---------------------------------------------------------------------------

  /// Construye la sección de actividades del trabajo.  Incluye un
  /// menú desplegable para filtrar por cliente, un campo de búsqueda
  /// para filtrar por texto y la lista de actividades filtradas.  Al
  /// seleccionar un cliente en el menú se actualiza la lista.
  // Pestaña de actividades.  Construye la sección de actividades con
  // filtros por cliente y búsqueda.  Además, filtra las actividades
  // según el rol del usuario: los técnicos sólo ven sus propias
  // actividades.
  Widget _buildActivitiesTab() {
    final asignadosVM = context.watch<TrabajosAsignadosViewModel>();
    final clientesVM = context.watch<ClientesViewModel>();
    final usuariosVM = context.watch<UsuariosViewModel>();
    // Obtener asignaciones asociadas al trabajo.  Considerar tanto el id
    // del catálogo, el id de la asignación como el título.
    var asignaciones = asignadosVM.trabajos.where((a) {
      final matchesId = a.trabajoId == widget.job.id || a.id == widget.job.id;
      final matchesTitle = a.tituloTrabajo == widget.job.titulo;
      return matchesId || matchesTitle;
    }).toList();
    // Filtrar por técnico si el usuario es PERF_TEC
    if (widget.role == 'PERF_TEC') {
      final currentUser = usuariosVM.usuarios.firstWhere(
        (u) => u.nombre == widget.userName,
        orElse: () => Usuario(
          id: '',
          authUid: '',
          nombre: widget.userName,
          email: '',
          idEmpresa: '',
          perfilId: '',
        ),
      );
      final currentUserId = currentUser.id;
      if (currentUserId.isNotEmpty) {
        asignaciones = asignaciones
            .where((a) => a.tecnicosAsignados.contains(currentUserId))
            .toList();
      }
    }
    // Construir el conjunto de ids de clientes de estas asignaciones
    final Set<String> clientIds = {};
    for (final a in asignaciones) {
      if (a.clienteId.isNotEmpty) clientIds.add(a.clienteId);
    }
    // Agregar clientes del catálogo del trabajo
    if (widget.job.clienteId.isNotEmpty) clientIds.add(widget.job.clienteId);
    if (widget.job.cliente.isNotEmpty) clientIds.add(widget.job.cliente);
    for (final c in widget.job.clientesAsignados) {
      if (c.isNotEmpty) clientIds.add(c);
    }
    // Mapeo a instancias de Cliente
    final List<Cliente> assignedClients = [];
    for (final id in clientIds) {
      final match = clientesVM.clientes.firstWhere(
        (c) => c.id == id || c.nombre == id,
        orElse: () => Cliente(
          id: id,
          nombre: id,
          razonSocial: '',
          personaContacto: '',
          telefono: '',
          correo: '',
          direccion: '',
        ),
      );
      if (assignedClients.every((ac) => ac.id != match.id)) {
        assignedClients.add(match);
      }
    }
    assignedClients.sort((a, b) => a.nombre.compareTo(b.nombre));
    final dropdownItems = <DropdownMenuItem<String>>[
      DropdownMenuItem(value: '', child: const Text('Todos')),
    ];
    for (final client in assignedClients) {
      dropdownItems.add(
        DropdownMenuItem(value: client.id, child: Text(client.nombre)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Actividades',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (dropdownItems.length > 1)
          DropdownButtonFormField<String>(
            value: _clientFilter,
            items: dropdownItems,
            decoration: const InputDecoration(
              labelText: 'Filtrar por cliente',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              setState(() {
                _clientFilter = value ?? '';
              });
            },
          ),
        if (dropdownItems.length > 1) const SizedBox(height: 8),
        TextField(
          decoration: const InputDecoration(
            labelText: 'Buscar actividad',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            setState(() {
              _activitySearch = value.toLowerCase().trim();
            });
          },
        ),
        const SizedBox(height: 8),
        // Lista de actividades filtrada por cliente, búsqueda y rol
        _buildActivitiesList(),
        const SizedBox(height: 12),
        if (widget.role == 'PERF_TEC' || widget.role == 'PERF_ADMIN')
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _openAddActivityDialog,
              icon: const Icon(Icons.add),
              label: const Text('Registrar actividad'),
            ),
          ),
      ],
    );
  }

  // Pestaña de técnicos.  Muestra la lista de técnicos asignados al
  // trabajo.  Si el usuario tiene rol de técnico, sólo se muestra
  // información del propio técnico.  Para otros roles se enumeran
  // todos los técnicos asignados en las diferentes asignaciones del
  // trabajo.
  Widget _buildTechniciansTab() {
    final asignadosVM = context.watch<TrabajosAsignadosViewModel>();
    final usuariosVM = context.watch<UsuariosViewModel>();
    // Obtener asignaciones asociadas al trabajo (por id o título).
    var asignaciones = asignadosVM.trabajos.where((a) {
      final matchesId = a.trabajoId == widget.job.id || a.id == widget.job.id;
      final matchesTitle = a.tituloTrabajo == widget.job.titulo;
      return matchesId || matchesTitle;
    }).toList();
    // Determinar id del usuario actual a partir del nombre.  Si no
    // se encuentra el usuario, se deja vacío.
    final currentUser = usuariosVM.usuarios.firstWhere(
      (u) => u.nombre == widget.userName,
      orElse: () => Usuario(
        id: '',
        authUid: '',
        nombre: widget.userName,
        email: '',
        idEmpresa: '',
        perfilId: '',
      ),
    );
    final currentUserId = currentUser.id;
    // Si el rol es técnico filtrar asignaciones donde participe el usuario
    if (widget.role == 'PERF_TEC' && currentUserId.isNotEmpty) {
      asignaciones = asignaciones
          .where((a) => a.tecnicosAsignados.contains(currentUserId))
          .toList();
    }
    // Construir conjunto de técnicos a partir de las asignaciones
    final Set<String> techIds = {};
    for (final a in asignaciones) {
      for (final tid in a.tecnicosAsignados) {
        if (tid.isNotEmpty) techIds.add(tid);
      }
    }
    // Si el rol es técnico, sólo se muestra el propio técnico incluso
    // aunque no haya asignaciones en la lista filtrada (por seguridad).
    if (widget.role == 'PERF_TEC') {
      // Buscar información del técnico actual
      final tech = usuariosVM.usuarios.firstWhere(
        (u) => u.id == currentUserId,
        orElse: () => Usuario(
          id: currentUserId,
          authUid: '',
          nombre: widget.userName,
          email: '',
          idEmpresa: '',
          perfilId: '',
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Técnico asignado',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.person),
              title: Text(tech.nombre),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tech.email.isNotEmpty)
                    Text(
                      'Correo: ${tech.email}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  if (tech.telefono.isNotEmpty)
                    Text(
                      'Teléfono: ${tech.telefono}',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    // Para roles distintos a técnico, mostrar la lista de todos los técnicos
    final List<Usuario> techList = [];
    for (final id in techIds) {
      final user = usuariosVM.usuarios.firstWhere(
        (u) => u.id == id,
        orElse: () => Usuario(
          id: id,
          authUid: '',
          nombre: id,
          email: '',
          idEmpresa: '',
          perfilId: '',
        ),
      );
      // Evitar duplicados
      if (techList.every((t) => t.id != user.id)) {
        techList.add(user);
      }
    }
    techList.sort((a, b) => a.nombre.compareTo(b.nombre));
    if (techList.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text('No hay técnicos asignados a este trabajo.'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Técnicos asignados',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...techList.map((tech) {
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.person),
              title: Text(tech.nombre),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tech.email.isNotEmpty)
                    Text(
                      'Correo: ${tech.email}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  if (tech.telefono.isNotEmpty)
                    Text(
                      'Teléfono: ${tech.telefono}',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ],
    );
  }
}
