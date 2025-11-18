import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/models/cliente.dart';
import 'package:anubis_gpt_logo/views/clients/client_edit_page.dart';
import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
// Importar viewmodel y modelo de problemas para mostrar desde el
// icono de notificaciones.
import 'package:anubis_gpt_logo/presentation/viewmodels/problemas_viewmodel.dart';
import 'package:anubis_gpt_logo/models/problem.dart';
import 'package:anubis_gpt_logo/models/job.dart';
// Importar viewmodels para trabajos y gastos para asociar problemas a
// entidades específicas (trabajos o gastos) desde esta página.
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:anubis_gpt_logo/models/trabajo_asignado.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/gastos_viewmodel.dart';
// Importar la página de problemas para navegar desde el icono
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';
// Nueva vista detallada del cliente con pestañas
import 'package:anubis_gpt_logo/views/clients/client_tabs_page.dart';

class ClientsPage extends StatefulWidget {
  const ClientsPage({
    super.key,
    required this.userName,
    required this.role,
    required this.userId,
    required this.empresaId,
  });
  final String userName;
  final String role;
  final String userId;
  final String empresaId;

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  final TextEditingController _searchController = TextEditingController();

  void _assignJobs(Cliente client) async {
    final trabajosVM = context.read<TrabajosViewModel>();
    final trabajos = List<Trabajo>.from(trabajosVM.trabajos);
    final asignadosVM = context.read<TrabajosAsignadosViewModel>();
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
                          'Costo: \$${t.costo.toStringAsFixed(2)}',
                        ),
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
                    final navigator = Navigator.of(context);
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    for (final id in tempSelected) {
                      final idx = trabajos.indexWhere((j) => j.id == id);
                      if (idx == -1) continue;
                      final trabajo = trabajos[idx];
                      final nuevoAsignado = TrabajoAsignado(
                        id: '',
                        clienteId: client.id,
                        trabajoId: trabajo.id,
                        tituloTrabajo: trabajo.titulo,
                        precioBase: trabajo.costo,
                        precioFinal: trabajo.costo,
                        estado: 'Pendiente',
                        fechaInicio: DateTime.now(),
                        fechaFin: DateTime.now(),
                        proximaFecha: trabajo.esCiclico
                            ? DateTime.now().add(const Duration(days: 365))
                            : null,
                        esCiclico: trabajo.esCiclico,
                        frecuenciaCiclico: trabajo.frecuenciaCiclico,
                        tecnicosAsignados: const [],
                        empresaId: trabajo.empresaId,
                        activo: true,
                        fechaCreacion: DateTime.now(),
                        fechaActualizacion: DateTime.now(),
                        creadoPor: '',
                        actualizadoPor: '',
                      );
                      await asignadosVM.agregar(nuevoAsignado);
                    }
                    await asignadosVM.cargarTrabajosAsignados();
                    navigator.pop();
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                        content: Text('Trabajos asignados correctamente.'),
                      ),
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

  // (El _openProblemsDialog lo dejo igual, lo omito aquí por espacio
  // porque no toca nada del mapa; puedes conservar tu versión tal cual)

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
    final viewModel = context.watch<ClientesViewModel>();
    final allClients = viewModel.clientes;
    final clients = allClients
        .where(
          (c) =>
              widget.empresaId.isEmpty ||
              c.empresaId.isEmpty ||
              c.empresaId == widget.empresaId,
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clientes'),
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
                padding: const EdgeInsets.only(bottom: 80),
                itemCount: clients.length,
                itemBuilder: (context, index) {
                  final client = clients[index];

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(
                        client.nombre,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Contacto: ${client.personaContacto}',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: Colors.black54),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ClientTabsPage(
                              client: client,
                              userId: widget.userId,
                              empresaId: widget.empresaId,
                              role: widget.role,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final clientesVM = context.read<ClientesViewModel>();
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ClientEditPage(
                client: null,
                userId: widget.userId,
                empresaId: widget.empresaId,
              ),
            ),
          );
          await clientesVM.cargarClientes();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Puedes conservar _ClientAccordion y _InfoRow si los usas en otra parte;
// ya no muestran mapa, así que los dejo tal cual o elimínalos si no se usan.
