import 'package:flutter/material.dart';

import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:anubis_gpt_logo/models/trabajo_asignado.dart';
import 'package:anubis_gpt_logo/models/cliente.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/views/jobs/job_form_page.dart';
import 'package:anubis_gpt_logo/views/jobs/job_detail_page.dart';

import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
import 'package:anubis_gpt_logo/views/problems/problems_page.dart';
import 'package:anubis_gpt_logo/models/usuario.dart';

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
  // Indica si los filtros están visibles debajo de la barra de búsqueda.
  bool _filtrosVisibles = false;
  // ----------------------------------------------------

  /// Construye el panel de filtros para la página "Mis trabajos".
  /// Este panel incluye desplegables para seleccionar estado,
  /// cliente y técnico.  Se utiliza dentro de un AnimatedSwitcher
  /// para animar su aparición y desaparición.  El parámetro
  /// [estadosOpc], [clientesOpc] y [tecnicosOpc] deben incluir la
  /// opción 'Todos' como primera entrada.
  Widget _buildFilterPanel(
    List<String> estadosOpc,
    List<String> clientesOpc,
    List<String> tecnicosOpc,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownSearch<String>(
                items: (String filter, LoadProps? loadProps) => estadosOpc,
                selectedItem: _filtroEstado == 'Todos' ? null : _filtroEstado,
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
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownSearch<String>(
                items: (String filter, LoadProps? loadProps) => clientesOpc,
                selectedItem: _filtroCliente == 'Todos' ? null : _filtroCliente,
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
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownSearch<String>(
                items: (String filter, LoadProps? loadProps) => tecnicosOpc,
                selectedItem: _filtroTecnico == 'Todos' ? null : _filtroTecnico,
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
            ),
          ],
        ),
      ],
    );
  }

  /// Convierte una lista de [TrabajoAsignado] a una lista de [Trabajo]
  /// utilizando la información del catálogo.  Si no se encuentra un
  /// trabajo en el catálogo, se conservan los campos básicos del
  /// asignado.  Esta función se usa para reutilizar widgets que
  /// esperan instancias de [Trabajo].
  List<Trabajo> _convertAsignaciones(
    List<TrabajoAsignado> asignaciones,
    List<Trabajo> catalogo,
  ) {
    // Obtener la lista de clientes para convertir los IDs en nombres.
    final clientesVM = context.read<ClientesViewModel>();
    final clientesList = clientesVM.clientes;
    final usuariosVM = context.read<UsuariosViewModel>();
    final usuariosList = usuariosVM.usuarios;
    return asignaciones.map((a) {
      // Obtener el trabajo de catálogo o construir uno mínimo si no existe.
      final Trabajo base = catalogo.firstWhere(
        (t) => t.id == a.trabajoId,
        orElse: () => Trabajo(
          id: a.trabajoId,
          titulo: a.tituloTrabajo.isNotEmpty ? a.tituloTrabajo : a.trabajoId,
          cliente: '',
          clienteId: a.clienteId.isNotEmpty ? a.clienteId : '',
          fechaInicio: a.fechaInicio,
          fechaFin: a.fechaFin,
          estado: a.estado.replaceAll('_', ' '),
          descripcion: '',
          costo: a.precioFinal,
          esCiclico: a.esCiclico,
          frecuenciaCiclico: a.frecuenciaCiclico,
          proximaFecha: a.proximaFecha,
          empleadosAsignados: a.tecnicosAsignados,
          clientesAsignados: const [],
          empresaId: a.empresaId,
        ),
      );
      // Encontrar el nombre del cliente asociado a la asignación
      String clientName = '';
      if (a.clienteId.isNotEmpty) {
        final match = clientesList.firstWhere(
          (c) => c.id == a.clienteId,
          orElse: () => Cliente(
            id: a.clienteId,
            nombre: a.clienteId,
            razonSocial: '',
            personaContacto: '',
            telefono: '',
            correo: '',
            direccion: '',
          ),
        );
        clientName = match.nombre;
      }
      // Utilizar el nombre del cliente tanto en `cliente` como en
      // `clientesAsignados` para soportar múltiples clientes.
      final clientesAsignados = <String>[];
      if (clientName.isNotEmpty) {
        clientesAsignados.add(clientName);
      }

      // Convertir la lista de técnicos asignados (ids) en nombres para
      // mostrar en las tarjetas y filtros.  Si el nombre no se
      // encuentra, se conserva el id.
      final List<String> techNames = a.tecnicosAsignados.map((techId) {
        final user = usuariosList.firstWhere(
          (u) => u.id == techId,
          orElse: () => Usuario(
            id: '',
            authUid: '',
            nombre: techId,
            email: '',
            idEmpresa: '',
            perfilId: '',
          ),
        );
        return user.nombre;
      }).toList();
      return Trabajo(
        // Utilizar siempre el identificador del catálogo de trabajo (trabajoId)
        // para garantizar que al editar se modifique el documento correcto.
        // El identificador de la asignación (a.id) no debe usarse como id del
        // trabajo, ya que pertenece a otra colección.
        id: a.trabajoId,
        titulo: a.tituloTrabajo.isNotEmpty ? a.tituloTrabajo : base.titulo,
        cliente: clientName.isNotEmpty ? clientName : base.cliente,
        clienteId: a.clienteId.isNotEmpty ? a.clienteId : base.clienteId,
        fechaInicio: a.fechaInicio,
        fechaFin: a.fechaFin,
        estado: a.estado.replaceAll('_', ' '),
        descripcion: base.descripcion,
        costo: base.costo,
        esCiclico: a.esCiclico,
        frecuenciaCiclico: a.frecuenciaCiclico,
        proximaFecha: a.proximaFecha,
        empleadosAsignados: techNames,
        clientesAsignados: clientesAsignados.isNotEmpty
            ? clientesAsignados
            : (base.cliente.isNotEmpty ? [base.cliente] : <String>[]),
        empresaId: base.empresaId.isNotEmpty ? base.empresaId : a.empresaId,
        fechaCreacion: base.fechaCreacion,
        fechaActualizacion: base.fechaActualizacion,
        creadoPor: base.creadoPor,
        actualizadoPor: base.actualizadoPor,
        latitud: base.latitud,
        longitud: base.longitud,
      );
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Cargar trabajos asignados para obtener el estado actual de cada trabajo
      context.read<TrabajosAsignadosViewModel>().cargarTrabajosAsignados();
      // Cargar el catálogo de trabajos para disponer de títulos y costos
      context.read<TrabajosViewModel>().cargarTrabajos();
      // Cargar clientes para poder mostrar los nombres en filtros y tarjetas
      context.read<ClientesViewModel>().cargarClientes();
      // Cargar usuarios para disponer de los nombres de técnicos
      context.read<UsuariosViewModel>().cargarUsuarios();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    // Buscar sobre trabajos asignados en lugar del catálogo
    context.read<TrabajosAsignadosViewModel>().buscar(query);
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
              // Búsqueda y filtro: barra de búsqueda y botón de filtros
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
              // Panel de filtros animado: se construye al vuelo
              // utilizando los valores calculados del ViewModel y se
              // envuelve en un AnimatedSwitcher para animar la
              // expansión y contracción.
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
                    ? Consumer2<TrabajosAsignadosViewModel, TrabajosViewModel>(
                        builder: (context, asignadosVM, trabajosVM, child) {
                          // Convertir asignaciones a Trabajos para obtener
                          // listas de estados, clientes y técnicos
                          final List<Trabajo> listaTrabajos =
                              _convertAsignaciones(
                                  asignadosVM.trabajos, trabajosVM.trabajos);
                          final estados = <String>{};
                          final clientes = <String>{};
                          final tecnicos = <String>{};
                          for (final t in listaTrabajos) {
                            if (t.estado.isNotEmpty) estados.add(t.estado);
                            if (t.cliente.isNotEmpty) clientes.add(t.cliente);
                            for (final techId in t.empleadosAsignados) {
                              if (techId.isNotEmpty) {
                                final usuariosVM =
                                    context.read<UsuariosViewModel>();
                                final user = usuariosVM.usuarios.firstWhere(
                                  (u) => u.id == techId,
                                  orElse: () => Usuario(
                                    id: '',
                                    authUid: '',
                                    nombre: techId,
                                    email: '',
                                    idEmpresa: '',
                                    perfilId: '',
                                  ),
                                );
                                tecnicos.add(user.nombre);
                              }
                            }
                          }
                          final estadosOpc = ['Todos', ...estados.toList()..sort()];
                          final clientesOpc = ['Todos', ...clientes.toList()..sort()];
                          final tecnicosOpc = ['Todos', ...tecnicos.toList()..sort()];
                          return Padding(
                            padding:
                                const EdgeInsets.only(top: 8.0, bottom: 12.0),
                            child: _buildFilterPanel(
                              estadosOpc,
                              clientesOpc,
                              tecnicosOpc,
                            ),
                          );
                        },
                      )
                    : const SizedBox.shrink(),
              ),
              // Añadir espacio vertical cuando los filtros están ocultos
              if (!_filtrosVisibles) const SizedBox(height: 12),
              // -----------------------------------------------------
              Expanded(
                child: Consumer2<TrabajosAsignadosViewModel, TrabajosViewModel>(
                  builder: (context, asignadosVM, trabajosVM, child) {
                    // Convertir las asignaciones a instancias de Trabajo con estado y otros
                    final List<Trabajo> converted =
                        _convertAsignaciones(asignadosVM.trabajos, trabajosVM.trabajos);

                    // 1. Filtrar por rol (técnico ve solo los suyos)
                    Iterable<Trabajo> trabajosBase = converted;
                    if (widget.role == 'PERF_TEC') {
                      trabajosBase = trabajosBase.where(
                        (t) => t.empleadosAsignados.contains(widget.userName),
                      );
                    }

                    // 2. Aplicar filtros de estado, cliente, técnico
                    final List<Trabajo> filteredJobs = trabajosBase.where((t) {
                      if (_filtroEstado != 'Todos' && t.estado != _filtroEstado) {
                        return false;
                      }
                      if (_filtroCliente != 'Todos' && t.cliente != _filtroCliente) {
                        return false;
                      }
                      if (_filtroTecnico != 'Todos') {
                        // Convertir ids a nombres y verificar si contienen el filtro
                        final usuariosVM = context.read<UsuariosViewModel>();
                        final nombresTecs = t.empleadosAsignados.map((id) {
                          final user = usuariosVM.usuarios.firstWhere(
                            (u) => u.id == id,
                            orElse: () => Usuario(
                              id: '',
                              authUid: '',
                              nombre: id,
                              email: '',
                              idEmpresa: '',
                              perfilId: '',
                            ),
                          );
                          return user.nombre;
                        }).toList();
                        if (!nombresTecs.contains(_filtroTecnico)) {
                          return false;
                        }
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
                            // Navegar al detalle y recargar asignaciones al volver
                            final asignadosVM2 = context.read<TrabajosAsignadosViewModel>();
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => JobDetailPage(
                                  job: trabajo,
                                  role: widget.role,
                                  userName: widget.userName,
                                ),
                              ),
                            );
                            await asignadosVM2.cargarTrabajosAsignados();
                            await context.read<TrabajosViewModel>().cargarTrabajos();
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
    // Normalizar el estado reemplazando guiones bajos por espacios y
    // convirtiendo a minúsculas para asegurar coincidencias
    final e = trabajo.estado.replaceAll('_', ' ').toLowerCase();
    switch (e) {
      case 'pendiente':
        return scheme.error;
      case 'en progreso':
        return scheme.primary;
      case 'completo':
      case 'finalizado':
        return Colors.green;
      case 'cancelado':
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
    // Los técnicos sólo ven tarjetas simples; otros roles pueden editar.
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
                            // Botón para cambiar el estado del trabajo asignado.
                            // Se muestra un menú desplegable con las
                            // opciones de estado.  Al seleccionar
                            // una opción se actualizan todas las
                            // asignaciones del trabajo en el
                            // provider.  El botón está separado por
                            // un espacio horizontal.
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
                              tooltip: 'Cambiar estado',
                              onSelected: (String nuevoEstado) async {
                                // Normalizar el estado para coincidir con
                                // la forma almacenada en Firestore.  Por
                                // ejemplo: 'En progreso' -> 'En_progreso'.
                                String estadoFirestore;
                                switch (nuevoEstado.toLowerCase()) {
                                  case 'en progreso':
                                    estadoFirestore = 'En_progreso';
                                    break;
                                  case 'completo':
                                    estadoFirestore = 'Finalizado';
                                    break;
                                  case 'cancelado':
                                    estadoFirestore = 'Cancelado';
                                    break;
                                  default:
                                    estadoFirestore = 'Pendiente';
                                }
                                // Obtener el ViewModel de asignaciones
                                final asignadosVM =
                                    context.read<TrabajosAsignadosViewModel>();
                                // Actualizar cada asignación que
                                // corresponda a este trabajo.  Si
                                // nuevoEstado es 'Cancelado' se
                                // inactiva la asignación; de lo
                                // contrario se actualiza el campo
                                // estado.  También se actualiza
                                // fechaActualizacion y
                                // actualizadoPor con la hora actual y
                                // un id vacío (o el nombre del
                                // usuario si estuviera disponible).
                                final now = DateTime.now();
                                final matching = asignadosVM.trabajos.where(
                                  (a) =>
                                      a.trabajoId == trabajo.id ||
                                      a.tituloTrabajo == trabajo.titulo,
                                );
                                for (final a in matching) {
                                  if (nuevoEstado.toLowerCase() == 'cancelado') {
                                    // Cancelar la asignación (lógica de borrado
                                    // lógico).
                                    await asignadosVM.cancelar(a.id);
                                  } else {
                                    final updated = a.copyWith(
                                      estado: estadoFirestore,
                                      fechaActualizacion: now,
                                      actualizadoPor: '',
                                    );
                                    await asignadosVM.actualizar(updated);
                                  }
                                }
                                // Volver a cargar trabajos asignados
                                await asignadosVM.cargarTrabajosAsignados();
                                // También recargar el catálogo de
                                // trabajos para reflejar los cambios
                                // en la lista general.
                                await context
                                    .read<TrabajosViewModel>()
                                    .cargarTrabajos();
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(value: 'Pendiente', child: Text('Pendiente')),
                                PopupMenuItem(value: 'En progreso', child: Text('En progreso')),
                                PopupMenuItem(value: 'Completo', child: Text('Completo')),
                                PopupMenuItem(value: 'Cancelado', child: Text('Cancelado')),
                              ],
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
                       icon: const Icon(Icons.edit, color: Colors.grey),
                      tooltip: 'Editar trabajo',
                      onPressed: () async {
                        // Antes de navegar al formulario de edición,
                        // asegurarnos de que las asignaciones estén
                        // cargadas para poder pre‑seleccionar clientes
                        // y técnicos.  Luego recargar el catálogo
                        // de trabajos al volver.
                        final asignadosVM = context.read<TrabajosAsignadosViewModel>();
                        await asignadosVM.cargarTrabajosAsignados();
                        final trabajosVM = context.read<TrabajosViewModel>();
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => JobFormPage(job: trabajo, role: role),
                          ),
                        );
                        await trabajosVM.cargarTrabajos();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 6),
              // Mostrar uno o varios clientes de forma limpia.  Si hay
              // múltiples clientes se usa el prefijo "Clientes".
              Builder(
                builder: (context) {
                  final List<String> listaClientes = trabajo.clientesAsignados.isNotEmpty
                      ? trabajo.clientesAsignados
                      : (trabajo.cliente.isNotEmpty
                          ? [trabajo.cliente]
                          : <String>[]);
                  final clientText = listaClientes.isNotEmpty
                      ? listaClientes.join(', ')
                      : '(Sin cliente)';
                  final prefix = listaClientes.length > 1 ? 'Clientes: ' : 'Cliente: ';
                  return Text(
                    '$prefix$clientText',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.black54),
                  );
                },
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
