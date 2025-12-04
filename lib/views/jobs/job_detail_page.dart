import 'package:anubis_gpt_logo/models/usuario.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'package:anubis_gpt_logo/models/job.dart';
// Importar el modelo de TrabajoAsignado para poder crear instancias de
// asignaciones y utilizarlas como tipo genérico en mapas y listas.
import 'package:anubis_gpt_logo/models/trabajo_asignado.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/usuarios_viewmodel.dart';
// Importar ViewModel y modelos para gestionar actividades.
import 'package:anubis_gpt_logo/presentation/viewmodels/actividades_viewmodel.dart';
import 'package:anubis_gpt_logo/models/actividad.dart';
import 'package:anubis_gpt_logo/models/cliente.dart';
import 'package:anubis_gpt_logo/widgets/cliente_mini_map_section.dart';
import 'package:anubis_gpt_logo/views/jobs/job_form_page.dart';
import 'package:anubis_gpt_logo/widgets/activity_item.dart';
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';
import 'package:anubis_gpt_logo/widgets/activity_dialog.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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

  // Variables para búsqueda y filtro de clientes
  final TextEditingController _clientSearchController = TextEditingController();
  String _clientStatusFilter = 'Todos';
  bool _showClientFilters = false;
  DateTime? _clientFilterStartDate;
  DateTime? _clientFilterEndDate;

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
      clientesVM.cargarClientes(widget.job.empresaId);
      asignadosVM.cargarTrabajosAsignados(widget.job.empresaId);
      // Cargar usuarios (técnicos) para poder mostrar los nombres en la
      // pestaña de técnicos.  Esto se hace sólo una vez al mostrar
      // el detalle para no recargar datos innecesarios en cada rebuild.
      final usuariosVM = context.read<UsuariosViewModel>();
      if (usuariosVM.usuarios.isEmpty) {
        usuariosVM.cargarUsuarios(widget.job.empresaId);
      }
    });
  }

  @override
  void dispose() {
    _clientSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final job = widget.job;
    if (widget.role == 'PERF_TEC') {
      debugPrint('[TECHNICIAN_VIEW] JobDetailPage build:');
      debugPrint('  Job ID: ${job.id}');
      debugPrint('  Title: ${job.titulo}');
      debugPrint('  Status: ${job.estado}');
    }
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) {
          // Usar Builder para obtener el TabController del contexto

          return Scaffold(
            appBar: AppBar(
              title: Text(job.titulo),
              actions: [
                if (widget.role != 'PERF_TEC')
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Editar trabajo',
                    onPressed: () async {
                      final asignadosVM = context
                          .read<TrabajosAsignadosViewModel>();
                      await asignadosVM.cargarTrabajosAsignados(
                        widget.job.empresaId,
                      );
                      final trabajosVM = context.read<TrabajosViewModel>();
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              JobFormPage(job: job, role: widget.role),
                        ),
                      );
                      await trabajosVM.cargarTrabajos(widget.job.empresaId);
                      setState(() {});
                    },
                  ),
              ],
              bottom: TabBar(
                tabs: [
                  Tab(text: t.clientsTab),
                  Tab(text: t.activitiesTab),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _buildClientsTab(),
                ),
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _buildActivitiesTab(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Muestra un diálogo para asignar un cliente al trabajo o editar una asignación existente.
  /// [assignment] es la asignación a editar (null si es nueva).
  /// [preselectedClient] es el cliente a preseleccionar (útil si venimos de una tarjeta de cliente).
  Future<void> _showAssignClientDialog({
    TrabajoAsignado? assignment,
    Cliente? preselectedClient,
  }) async {
    final t = AppLocalizations.of(context)!;
    final clientesVM = context.read<ClientesViewModel>();
    final asignadosVM = context.read<TrabajosAsignadosViewModel>();

    // Variables de estado del diálogo
    // Siempre usamos multi selection
    List<Cliente> selectedClients = [];

    // Obtener asignaciones actuales de este trabajo
    final currentAssignments = asignadosVM.trabajos
        .where((a) => a.trabajoId == widget.job.id || a.id == widget.job.id)
        .toList();

    final assignedClientIds = currentAssignments
        .map((a) => a.clienteId)
        .toSet();

    // Si venimos de editar una asignación específica, la preseleccionamos
    if (assignment != null) {
      try {
        final client = clientesVM.clientes.firstWhere(
          (c) => c.id == assignment.clienteId,
        );
        selectedClients.add(client);
      } catch (_) {}
    }
    // Si venimos de la tarjeta de cliente (botón +), lo preseleccionamos
    else if (preselectedClient != null) {
      selectedClients.add(preselectedClient);
    }
    // Si es modo "nuevo" general, preseleccionamos todos los ya asignados
    // para que el usuario vea el estado actual.
    // NOTA: Decisión de diseño: ¿Queremos preseleccionar TODOS los asignados siempre?
    // Si editamos uno solo, tal vez solo queramos ver ese.
    // Pero el requerimiento es "igual a la de nueva asignación".
    // En nueva asignación, mostramos los ya asignados.
    // Así que vamos a cargar todos los asignados siempre, asegurando que estén en la lista.

    for (final client in clientesVM.clientes) {
      if (assignedClientIds.contains(client.id)) {
        // Evitar duplicados
        if (!selectedClients.any((c) => c.id == client.id)) {
          selectedClients.add(client);
        }
      }
    }

    List<String> selectedTechIds = [];
    if (assignment != null) {
      selectedTechIds = List.from(assignment.tecnicosAsignados);
    }

    DateTime? startDate = assignment?.fechaInicio ?? DateTime.now();
    DateTime? endDate = assignment?.fechaFin ?? DateTime.now();

    bool isCyclic = assignment?.esCiclico ?? false;
    String frequency = assignment?.frecuenciaCiclico ?? 'mensual';

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(t.manageAssignmentsTitle),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Selección de Cliente (Siempre Multi)
                      DropdownSearch<Cliente>.multiSelection(
                        items: (String? filter, LoadProps? loadProps) =>
                            clientesVM.clientes,
                        itemAsString: (Cliente c) => c.nombre,
                        selectedItems: selectedClients,
                        popupProps: PopupPropsMultiSelection.menu(
                          showSearchBox: true,
                          searchFieldProps: TextFieldProps(
                            decoration: InputDecoration(
                              labelText: t.searchClientsLabel,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        decoratorProps: DropDownDecoratorProps(
                          decoration: InputDecoration(
                            labelText: t.clientsTab,
                            border: OutlineInputBorder(),
                          ),
                        ),
                        compareFn: (item, selectedItem) =>
                            item.id == selectedItem.id,
                        onChanged: (List<Cliente> data) {
                          setStateDialog(() {
                            selectedClients = data;
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        t.assignmentUpdateNote,
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),

                      // Selección de Técnicos
                      Text(
                        t.techniciansSectionTitle,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Consumer<UsuariosViewModel>(
                        builder: (context, uVM, _) {
                          final tecnicos = uVM.usuarios
                              .where((u) => u.perfilId == 'PERF_TEC')
                              .toList();
                          final selectedTechs = tecnicos
                              .where((t) => selectedTechIds.contains(t.id))
                              .toList();

                          return DropdownSearch<Usuario>.multiSelection(
                            items: (String? filter, LoadProps? loadProps) =>
                                tecnicos,
                            itemAsString: (Usuario u) => u.nombre,
                            selectedItems: selectedTechs,
                            popupProps: const PopupPropsMultiSelection.menu(
                              showSearchBox: true,
                            ),
                            decoratorProps: DropDownDecoratorProps(
                              decoration: InputDecoration(
                                labelText: t.selectTechniciansLabel,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            onChanged: (List<Usuario> data) {
                              setStateDialog(() {
                                selectedTechIds = data
                                    .map((u) => u.id)
                                    .toList();
                              });
                            },
                            compareFn: (item, selectedItem) =>
                                item.id == selectedItem.id,
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Rango de Fechas o Fecha Única
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          isCyclic ? 'Fecha Inicio' : t.dateRangeLabel,
                        ),
                        subtitle: Text(
                          isCyclic
                              ? '${startDate?.day}/${startDate?.month}/${startDate?.year}'
                              : '${startDate?.day}/${startDate?.month}/${startDate?.year} - ${endDate?.day}/${endDate?.month}/${endDate?.year}',
                        ),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final List<DateTime?> initialValues = [];
                          if (startDate != null) initialValues.add(startDate);
                          if (!isCyclic && endDate != null) {
                            initialValues.add(endDate);
                          }

                          final config =
                              CalendarDatePicker2WithActionButtonsConfig(
                                calendarType: isCyclic
                                    ? CalendarDatePicker2Type.single
                                    : CalendarDatePicker2Type.range,
                              );

                          final results = await showCalendarDatePicker2Dialog(
                            context: context,
                            config: config,
                            dialogSize: const Size(325, 400),
                            value: initialValues,
                          );

                          if (results != null && results.isNotEmpty) {
                            setStateDialog(() {
                              startDate = results[0];
                              if (isCyclic) {
                                endDate = results[0];
                              } else {
                                endDate = results.length > 1
                                    ? results[1]
                                    : null;
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Opciones Cíclicas
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(t.cyclicalJobLabel),
                        value: isCyclic,
                        onChanged: (val) {
                          setStateDialog(() {
                            isCyclic = val;
                          });
                        },
                      ),
                      if (isCyclic)
                        DropdownButtonFormField<String>(
                          value: frequency,
                          decoration: InputDecoration(
                            labelText: t.frequencyLabel,
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'mensual',
                              child: Text(t.monthlyFrequency),
                            ),
                            DropdownMenuItem(
                              value: 'trimestral',
                              child: Text(t.quarterlyFrequency),
                            ),
                            DropdownMenuItem(
                              value: 'semestral',
                              child: Text(t.semiannualFrequency),
                            ),
                            DropdownMenuItem(
                              value: 'anual',
                              child: Text(t.annualFrequency),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setStateDialog(() {
                                frequency = val;
                              });
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(t.cancelButton),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (selectedClients.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(t.selectAtLeastOneClientError)),
                      );
                      return;
                    }

                    // Calcular próxima fecha si es cíclico
                    DateTime? nextDate;
                    if (isCyclic) {
                      // Validar que se haya seleccionado fecha de inicio
                      if (startDate == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Seleccione una fecha de inicio'),
                          ),
                        );
                        return;
                      }

                      // Para trabajos no cíclicos, validar rango completo
                      if (!isCyclic && endDate == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Seleccione un rango de fechas'),
                          ),
                        );
                        return;
                      }

                      // Asegurar fecha fin correcta para cíclicos
                      final effectiveEndDate = isCyclic ? startDate! : endDate!;

                      // Usar startDate (inicio) para calcular la próxima fecha
                      final baseDate = startDate!;

                      switch (frequency) {
                        case 'mensual':
                          nextDate = DateTime(
                            baseDate.year,
                            baseDate.month + 1,
                            baseDate.day,
                          );
                          break;
                        case 'trimestral':
                          nextDate = DateTime(
                            baseDate.year,
                            baseDate.month + 3,
                            baseDate.day,
                          );
                          break;
                        case 'semestral':
                          nextDate = DateTime(
                            baseDate.year,
                            baseDate.month + 6,
                            baseDate.day,
                          );
                          break;
                        case 'anual':
                          nextDate = DateTime(
                            baseDate.year + 1,
                            baseDate.month,
                            baseDate.day,
                          );
                          break;
                        default:
                          nextDate = DateTime(
                            baseDate.year,
                            baseDate.month + 1,
                            baseDate.day,
                          );
                      }
                    } else {
                      // Validación para no cíclicos
                      if (startDate == null || endDate == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Seleccione un rango de fechas'),
                          ),
                        );
                        return;
                      }
                    }

                    int processedCount = 0;

                    // Lógica de Bulk Upsert
                    for (final client in selectedClients) {
                      // Buscar si ya existe una asignación para este cliente
                      TrabajoAsignado? existingAssignment;
                      try {
                        existingAssignment = currentAssignments.firstWhere(
                          (a) => a.clienteId == client.id,
                        );
                      } catch (_) {}

                      if (existingAssignment != null) {
                        // ACTUALIZAR
                        final updatedAssignment = existingAssignment.copyWith(
                          fechaInicio: startDate,
                          fechaFin: endDate,
                          esCiclico: isCyclic,
                          frecuenciaCiclico: isCyclic ? frequency : null,
                          proximaFecha: nextDate,
                          tecnicosAsignados: selectedTechIds,
                          fechaActualizacion: DateTime.now(),
                          actualizadoPor: widget.userName,
                        );
                        await asignadosVM.actualizar(updatedAssignment);
                      } else {
                        // CREAR NUEVO
                        final newAssignment = TrabajoAsignado(
                          id: '', // Se genera en el backend o repositorio
                          trabajoId: widget.job.id,
                          tituloTrabajo: widget.job.titulo,
                          precioBase: widget.job.costo,
                          precioFinal: widget.job.costo,
                          clienteId: client.id,
                          estado: 'Pendiente',
                          fechaInicio: startDate ?? DateTime.now(),
                          fechaFin:
                              (isCyclic ? startDate : endDate) ??
                              DateTime.now(),
                          proximaFecha: nextDate,
                          esCiclico: isCyclic,
                          frecuenciaCiclico: isCyclic ? frequency : null,
                          tecnicosAsignados: selectedTechIds,
                          empresaId: widget.job.empresaId,
                          activo: true,
                          fechaCreacion: DateTime.now(),
                          fechaActualizacion: DateTime.now(),
                          creadoPor: widget.userName,
                          actualizadoPor: widget.userName,
                        );
                        await asignadosVM.agregar(newAssignment);
                      }
                      processedCount++;
                    }

                    if (mounted) {
                      Navigator.of(context).pop();
                      // Recargar datos
                      asignadosVM.cargarTrabajosAsignados(widget.job.empresaId);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            t.assignmentsProcessedMessage(processedCount),
                          ),
                        ),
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

  // ---------------------------------------------------------------------------
  // MAPA DEL TRABAJO (usa latitud / longitud del modelo Trabajo)
  // ---------------------------------------------------------------------------

  // Eliminado _buildMapSection: el detalle de mapa ha sido reemplazado por la sección de clientes asignados.

  // ---------------------------------------------------------------------------
  // LISTA DE ACTIVIDADES
  // ---------------------------------------------------------------------------

  // ---------------------------------------------------------------------------
  // FORMULARIO PARA AGREGAR ACTIVIDAD
  // ---------------------------------------------------------------------------

  /// Muestra un diálogo para agregar una nueva actividad asociada
  /// al trabajo actual.  A diferencia de la implementación
  /// anterior, esta versión delega el guardado en el
  /// [ActividadesViewModel], lo que asegura que se asignen los
  /// campos `empresaId`, `trabajoId` y `clienteId` correctamente.
  void _openAddActivityDialog() {
    // Obtener las asignaciones y clientes del trabajo
    final asignadosVM = context.read<TrabajosAsignadosViewModel>();
    final clientesVM = context.read<ClientesViewModel>();

    // Filtrar asignaciones de este trabajo
    final asignaciones = asignadosVM.trabajos.where((a) {
      final matchesId = a.trabajoId == widget.job.id || a.id == widget.job.id;
      final matchesTitle = a.tituloTrabajo == widget.job.titulo;
      return matchesId || matchesTitle;
    }).toList();

    // Recopilar IDs de clientes únicos usando Set para evitar duplicados
    final Set<String> clientIds = {};
    for (final a in asignaciones) {
      if (a.clienteId.isNotEmpty) clientIds.add(a.clienteId);
    }
    // Agregar cliente del catálogo si existe
    if (widget.job.clienteId.isNotEmpty) clientIds.add(widget.job.clienteId);
    for (final c in widget.job.clientesAsignados) {
      if (c.isNotEmpty) clientIds.add(c);
    }

    // Obtener instancias de Cliente únicas
    final List<Cliente> availableClients = [];
    final Set<String> addedClientIds = {}; // Para rastrear IDs ya agregados
    final Set<String> addedClientNames =
        {}; // Para rastrear nombres ya agregados

    print(
      'DEBUG _openAddActivityDialog: clientIds count = ${clientIds.length}',
    );
    for (final clientId in clientIds) {
      print('DEBUG _openAddActivityDialog: clientId = $clientId');
    }

    for (final id in clientIds) {
      // Evitar duplicados verificando si ya fue agregado
      if (addedClientIds.contains(id)) {
        print('DEBUG: Skipping duplicate client ID: $id');
        continue;
      }

      try {
        final cliente = clientesVM.clientes.firstWhere((c) => c.id == id);
        availableClients.add(cliente);
        addedClientIds.add(id);
        addedClientNames.add(cliente.nombre.toLowerCase());
        print('DEBUG: Added client ID=${cliente.id}, nombre=${cliente.nombre}');
      } catch (_) {
        // Solo crear cliente temporal si no existe ya uno con el mismo nombre
        final normalizedId = id.toLowerCase();
        if (!addedClientNames.contains(normalizedId)) {
          availableClients.add(
            Cliente(
              id: id,
              nombre: id,
              razonSocial: '',
              personaContacto: '',
              telefono: '',
              correo: '',
              direccion: '',
            ),
          );
          addedClientIds.add(id);
          addedClientNames.add(normalizedId);
          print('DEBUG: Added temporary client ID=$id');
        } else {
          print('DEBUG: Skipping temporary client "$id" - name already exists');
        }
      }
    }

    print(
      'DEBUG _openAddActivityDialog: Final availableClients count = ${availableClients.length}',
    );

    showDialog(
      context: context,
      builder: (context) {
        return ActivityDialog(
          trabajoId: widget.job.id,
          trabajoAsignadoId: '',
          clienteId: widget.job.clienteId,
          empresaId: widget.job.empresaId,
          userId: widget.userName,
          userName: widget.userName,
          availableClients: availableClients.isNotEmpty
              ? availableClients
              : null,
          availableAssignments: asignaciones.isNotEmpty ? asignaciones : null,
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
    final t = AppLocalizations.of(context)!;
    final asignadosVM = context.watch<TrabajosAsignadosViewModel>();
    final clientesVM = context.watch<ClientesViewModel>();
    final usuariosVM = context.watch<UsuariosViewModel>();
    // Obtener todas las asignaciones asociadas a este trabajo.
    var asignaciones = asignadosVM.trabajos.where((a) {
      final matchesId = a.trabajoId == widget.job.id || a.id == widget.job.id;
      final matchesTitle = a.tituloTrabajo == widget.job.titulo;
      return matchesId || matchesTitle;
    }).toList();
    // Si el usuario es técnico, filtrar sólo aquellas asignaciones en las
    // que participa.
    String currentUserId = '';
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
      currentUserId = currentUser.id;
      if (currentUserId.isNotEmpty) {
        asignaciones = asignaciones
            .where((a) => a.tecnicosAsignados.contains(currentUserId))
            .toList();
      }
    }

    if (widget.role == 'PERF_TEC') {
      debugPrint('[TECHNICIAN_VIEW] _buildClientsTab:');
      debugPrint('  Total assignments found: ${asignaciones.length}');
      for (final a in asignaciones) {
        debugPrint(
          '  Assignment: ${a.id} - Client: ${a.clienteId} - Status: ${a.estado}',
        );
      }
    }

    // Determinar la mejor asignación (según estado) por cada cliente.
    final Map<String, TrabajoAsignado> bestByClient = {};
    final Map<String, int> rankingIndexByClient = {};

    int _indexOfStatus(String status) {
      final normalized = status.replaceAll('_', ' ').toLowerCase();
      switch (normalized) {
        case 'en progreso':
          return 0;
        case 'pendiente':
          return 1;
        case 'completo':
        case 'finalizado':
          return 2;
        case 'cancelado':
          return 3;
        default:
          return 4;
      }
    }

    for (final a in asignaciones) {
      final clientId = a.clienteId;
      final idx = _indexOfStatus(a.estado);
      if (!bestByClient.containsKey(clientId)) {
        bestByClient[clientId] = a;
        rankingIndexByClient[clientId] = idx;
      } else {
        final currentIdx = rankingIndexByClient[clientId]!;
        if (idx < currentIdx) {
          bestByClient[clientId] = a;
          rankingIndexByClient[clientId] = idx;
        }
      }
    }

    void _addCatalogClient(String id) {
      if (id.isEmpty) return;
      String resolvedId = id;
      try {
        final client = clientesVM.clientes.firstWhere(
          (c) => c.id == id || c.nombre == id,
        );
        resolvedId = client.id;
      } catch (_) {}

      if (!bestByClient.containsKey(resolvedId)) {
        bestByClient[resolvedId] = TrabajoAsignado(
          id: '',
          trabajoId: widget.job.id,
          tituloTrabajo: widget.job.titulo,
          precioBase: 0.0,
          precioFinal: 0.0,
          clienteId: resolvedId,
          estado: 'Pendiente',
          fechaInicio: DateTime.now(),
          fechaFin: DateTime.now(),
          proximaFecha: null,
          esCiclico: false,
          frecuenciaCiclico: null,
          tecnicosAsignados: const [],
          empresaId: widget.job.empresaId,
          activo: true,
          fechaCreacion: null,
          fechaActualizacion: null,
          creadoPor: '',
          actualizadoPor: '',
        );
        rankingIndexByClient[resolvedId] = _indexOfStatus('Pendiente');
      }
    }

    if (widget.job.clienteId.isNotEmpty &&
        !widget.job.clientesAsignados.contains(widget.job.clienteId)) {
      _addCatalogClient(widget.job.clienteId);
    }

    for (final c in widget.job.clientesAsignados) {
      _addCatalogClient(c);
    }

    final List<Map<String, dynamic>> items = [];
    bestByClient.forEach((clientId, assign) {
      final client = clientesVM.clientes.firstWhere(
        (c) => c.id == clientId || c.nombre == clientId,
        orElse: () => Cliente(
          id: clientId,
          nombre: clientId,
          razonSocial: '',
          personaContacto: '',
          telefono: '',
          correo: '',
          direccion: '',
        ),
      );
      items.add({'client': client, 'assignment': assign});
    });

    items.sort((a, b) {
      final ca =
          rankingIndexByClient[(a['assignment'] as TrabajoAsignado)
              .clienteId] ??
          4;
      final cb =
          rankingIndexByClient[(b['assignment'] as TrabajoAsignado)
              .clienteId] ??
          4;
      if (ca != cb) return ca.compareTo(cb);
      final c1 = (a['client'] as Cliente).nombre;
      final c2 = (b['client'] as Cliente).nombre;
      return c1.compareTo(c2);
    });

    Color _statusColor(String status) {
      final e = status.replaceAll('_', ' ').toLowerCase();
      final scheme = Theme.of(context).colorScheme;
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

    // Aplicar filtros a la lista de items
    final query = _clientSearchController.text.trim().toLowerCase();
    final filteredItems = items.where((item) {
      final client = item['client'] as Cliente;
      final assign = item['assignment'] as TrabajoAsignado;

      // Filtro de texto (nombre del cliente)
      if (query.isNotEmpty && !client.nombre.toLowerCase().contains(query)) {
        return false;
      }

      // Filtro de estado
      if (_clientStatusFilter != 'Todos') {
        // Normalizar estado para comparación
        String assignStatus = assign.estado;
        if (assignStatus == 'En_progreso') assignStatus = 'En progreso';

        String filterStatus = _clientStatusFilter;
        if (filterStatus == 'En_progreso') filterStatus = 'En progreso';

        if (assignStatus.toLowerCase() != filterStatus.toLowerCase()) {
          return false;
        }
      }

      // Filtro de fecha
      if (_clientFilterStartDate != null && _clientFilterEndDate != null) {
        final start = DateTime(
          _clientFilterStartDate!.year,
          _clientFilterStartDate!.month,
          _clientFilterStartDate!.day,
        );
        final end = DateTime(
          _clientFilterEndDate!.year,
          _clientFilterEndDate!.month,
          _clientFilterEndDate!.day,
          23,
          59,
          59,
        );

        // Usar fechaInicio de la asignación
        if (assign.fechaInicio.isBefore(start) ||
            assign.fechaInicio.isAfter(end)) {
          return false;
        }
      }

      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Buscador y filtros
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _clientSearchController,
                decoration: InputDecoration(
                  labelText: t.searchClientLabel,
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(
                _showClientFilters ? Icons.filter_alt_off : Icons.filter_alt,
              ),
              tooltip: _showClientFilters
                  ? t.hideFiltersTooltip
                  : t.showFiltersTooltip,
              onPressed: () {
                setState(() {
                  _showClientFilters = !_showClientFilters;
                });
              },
            ),
          ],
        ),

        // Panel de filtros
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) {
            return SizeTransition(
              sizeFactor: animation,
              axisAlignment: -1.0,
              child: child,
            );
          },
          child: _showClientFilters
              ? Padding(
                  padding: const EdgeInsets.only(top: 12.0, bottom: 12.0),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: _clientStatusFilter,
                        decoration: InputDecoration(
                          labelText: t.statusLabel,
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'Todos',
                            child: Text(t.allOption),
                          ),
                          DropdownMenuItem(
                            value: 'Pendiente',
                            child: Text(t.jobStatusPending),
                          ),
                          DropdownMenuItem(
                            value: 'En_progreso',
                            child: Text(t.jobStatusInProgress),
                          ),
                          DropdownMenuItem(
                            value: 'Finalizado',
                            child: Text(t.jobStatusCompleted),
                          ),
                          DropdownMenuItem(
                            value: 'Cancelado',
                            child: Text(t.jobStatusCancelled),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _clientStatusFilter = val;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () async {
                          final results = await showCalendarDatePicker2Dialog(
                            context: context,
                            config: CalendarDatePicker2WithActionButtonsConfig(
                              calendarType: CalendarDatePicker2Type.range,
                            ),
                            dialogSize: const Size(325, 400),
                            value: [
                              _clientFilterStartDate,
                              _clientFilterEndDate,
                            ],
                          );
                          if (results != null && results.length >= 2) {
                            setState(() {
                              _clientFilterStartDate = results[0];
                              _clientFilterEndDate = results[1];
                            });
                          }
                        },
                        child: Text(
                          (_clientFilterStartDate != null &&
                                  _clientFilterEndDate != null)
                              ? '${t.rangeLabel}: ${_clientFilterStartDate!.day}/${_clientFilterStartDate!.month} - ${_clientFilterEndDate!.day}/${_clientFilterEndDate!.month}'
                              : t.selectDateRangeButton,
                        ),
                      ),
                      if (_clientFilterStartDate != null)
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _clientFilterStartDate = null;
                              _clientFilterEndDate = null;
                            });
                          },
                          child: Text(t.cleanDatesButton),
                        ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 16),

        if (widget.role != 'PERF_TEC') ...[
          ElevatedButton.icon(
            onPressed: () => _showAssignClientDialog(),
            icon: const Icon(Icons.person_add),
            label: Text(t.assignClientLabel),
          ),
          const SizedBox(height: 16),
        ],
        if (filteredItems.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              items.isEmpty
                  ? t.noClientsAssignedMessage
                  : t.noClientsFoundMessage,
            ),
          )
        else
          ...filteredItems.map((item) {
            final client = item['client'] as Cliente;
            final assign = item['assignment'] as TrabajoAsignado;
            final isAssigned = assign.id.isNotEmpty;
            final String estadoLabel = assign.estado.replaceAll('_', ' ');

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              color: isAssigned ? Colors.indigo.shade50 : Colors.white,
              elevation: isAssigned ? 0 : 2,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  backgroundColor: isAssigned
                      ? Colors.indigo
                      : Colors.grey.shade300,
                  child: Text(
                    client.nombre.isNotEmpty
                        ? client.nombre[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      color: isAssigned ? Colors.white : Colors.black54,
                    ),
                  ),
                ),
                title: Text(
                  client.nombre,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (client.telefono.isNotEmpty)
                      Text(
                        client.telefono,
                        style: TextStyle(
                          color: isAssigned
                              ? Colors.indigo.shade700
                              : Colors.grey[600],
                        ),
                      ),
                    if (isAssigned) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${assign.fechaInicio.day}/${assign.fechaInicio.month}/${assign.fechaInicio.year} - ${assign.fechaFin.day}/${assign.fechaFin.month}/${assign.fechaFin.year}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[800]),
                      ),
                      if (assign.proximaFecha != null)
                        Text(
                          'Próxima: ${assign.proximaFecha!.day}/${assign.proximaFecha!.month}/${assign.proximaFecha!.year}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[800],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ],
                ),
                // Mover acciones al trailing para un diseño más limpio
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isAssigned && widget.role != 'PERF_TEC')
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        color: Colors.indigo,
                        onPressed: () =>
                            _showAssignClientDialog(preselectedClient: client),
                      ),
                    if (isAssigned) ...[
                      // Estado (Dropdown para admin y técnico asignado)
                      if (widget.role != 'PERF_TEC' ||
                          (widget.role == 'PERF_TEC' &&
                              assign.tecnicosAsignados.contains(currentUserId)))
                        PopupMenuButton<String>(
                          tooltip: t.changeStatusTooltip,
                          onSelected: (String nuevoEstado) async {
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
                            final asignadosVM = context
                                .read<TrabajosAsignadosViewModel>();

                            if (nuevoEstado.toLowerCase() == 'cancelado') {
                              await asignadosVM.cancelar(
                                assign.id,
                                widget.job.empresaId,
                              );
                            } else {
                              final updated = assign.copyWith(
                                estado: estadoFirestore,
                                fechaActualizacion: DateTime.now(),
                                actualizadoPor: '',
                              );
                              await asignadosVM.actualizar(updated);
                            }
                            await asignadosVM.cargarTrabajosAsignados(
                              widget.job.empresaId,
                            );
                            await context
                                .read<TrabajosViewModel>()
                                .cargarTrabajos(widget.job.empresaId);
                            if (mounted) {
                              setState(() {});
                            }
                          },
                          itemBuilder: (context) {
                            final items = [
                              PopupMenuItem(
                                value: 'Pendiente',
                                child: Text(t.jobStatusPending),
                              ),
                              PopupMenuItem(
                                value: 'En progreso',
                                child: Text(t.jobStatusInProgress),
                              ),
                              PopupMenuItem(
                                value: 'Completo',
                                child: Text(t.jobStatusCompleted),
                              ),
                            ];
                            // Admin puede cancelar
                            if (widget.role != 'PERF_TEC') {
                              items.add(
                                PopupMenuItem(
                                  value: 'Cancelado',
                                  child: Text(t.jobStatusCancelled),
                                ),
                              );
                            }
                            return items;
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                estadoLabel,
                                style: TextStyle(
                                  color: _statusColor(assign.estado),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Icon(
                                Icons.arrow_drop_down,
                                color: _statusColor(assign.estado),
                                size: 20,
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor(assign.estado),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            estadoLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),

                      const SizedBox(width: 8),

                      // Botón de editar (solo admin)
                      if (widget.role != 'PERF_TEC')
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.grey),
                          tooltip: t.editAssignmentTooltip,
                          onPressed: () => _showAssignClientDialog(
                            assignment: assign,
                            preselectedClient: client,
                          ),
                        ),
                    ],
                  ],
                ),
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
  /// Muestra un modal inferior con la información detallada del
  /// [client], incluyendo un mini mapa si hay coordenadas
  /// disponibles.  Utiliza el widget [ClienteMiniMapSection] para
  /// mostrar la ubicación y presenta los datos básicos en un
  /// formato legible.
  void _showClientInfoModal(Cliente client) {
    // Obtener las asignaciones para este cliente en el contexto del
    // trabajo actual para determinar los técnicos asignados.
    final asignadosVM = context.read<TrabajosAsignadosViewModel>();
    final usuariosVM = context.read<UsuariosViewModel>();
    // Filtrar asignaciones del trabajo y cliente seleccionados.
    final jobId = widget.job.id;
    final jobTitle = widget.job.titulo;
    final asigs = asignadosVM.trabajos.where((a) {
      final matchesJob =
          a.trabajoId == jobId || a.id == jobId || a.tituloTrabajo == jobTitle;
      return matchesJob && a.clienteId == client.id;
    }).toList();
    // Construir la lista de técnicos a partir de las asignaciones.
    final Set<String> techIds = {};
    for (final a in asigs) {
      techIds.addAll(a.tecnicosAsignados);
    }
    final List<Usuario> techs = [];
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
      techs.add(user);
    }
    techs.sort((a, b) => a.nombre.compareTo(b.nombre));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return PopScope(
          canPop: false,
          child: _ClientInfoModalContent(
            client: client,
            techs: techs,
            asigs: asigs,
          ),
        );
      },
    );
  }

  Widget _buildActivitiesTab() {
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Buscador y Filtros
        TextField(
          decoration: InputDecoration(
            labelText: t.searchTooltip,
            prefixIcon: Icon(Icons.search),
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onChanged: (val) {
            setState(() {
              _activitySearch = val.toLowerCase();
            });
          },
        ),
        const SizedBox(height: 8),
        // Filtro de cliente
        Consumer<TrabajosAsignadosViewModel>(
          builder: (context, asignadosVM, _) {
            final clientesVM = context.read<ClientesViewModel>();
            final clientes = <Cliente>[];

            // Obtener asignaciones asociadas al trabajo
            final asignaciones = asignadosVM.trabajos.where((a) {
              final matchesId =
                  a.trabajoId == widget.job.id || a.id == widget.job.id;
              final matchesTitle = a.tituloTrabajo == widget.job.titulo;
              return matchesId || matchesTitle;
            }).toList();

            // Extraer IDs de clientes únicos de las asignaciones
            final assignedClientIds = asignaciones
                .map((a) => a.clienteId)
                .toSet();

            // Agregar clientes asignados a la lista
            for (final id in assignedClientIds) {
              try {
                final c = clientesVM.clientes.firstWhere((cl) => cl.id == id);
                if (!clientes.contains(c)) clientes.add(c);
              } catch (_) {
                // Si no se encuentra en el viewmodel, intentar crear uno básico si es necesario
                // o simplemente ignorar.
              }
            }

            // Ordenar clientes por nombre
            clientes.sort((a, b) => a.nombre.compareTo(b.nombre));

            return DropdownButtonFormField<String>(
              value: _clientFilter.isEmpty ? null : _clientFilter,
              decoration: InputDecoration(
                labelText: t.clientLabel,
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(value: null, child: Text(t.allOption)),
                ...clientes.map(
                  (c) => DropdownMenuItem(
                    value: c.id,
                    child: Text(c.nombre, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (val) {
                setState(() {
                  _clientFilter = val ?? '';
                });
              },
            );
          },
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _openAddActivityDialog,
          icon: const Icon(Icons.add),
          label: Text(t.registerActivityLabel),
        ),
        const SizedBox(height: 16),
        _buildActivitiesList(),
      ],
    );
  }

  Widget _buildActivitiesList() {
    final t = AppLocalizations.of(context)!;
    String jobId = widget.job.id;
    // Accedemos al ViewModel de clientes para resolver nombres a partir de IDs
    final clientesVM = context.read<ClientesViewModel>();

    // Intentar resolver el ID real del trabajo si el ID actual corresponde a una asignación.
    // Esto corrige el problema de navegación desde la Agenda, donde se pasa el ID de la asignación.
    final asignadosVM = context.read<TrabajosAsignadosViewModel>();
    try {
      final assignment = asignadosVM.trabajos.firstWhere((a) => a.id == jobId);
      jobId = assignment.trabajoId;
      if (widget.role == 'PERF_TEC') {
        debugPrint('[TECHNICIAN_VIEW] Resolved Job ID from Assignment: $jobId');
      }
    } catch (_) {
      // No es un ID de asignación, asumimos que es el ID del trabajo
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('actividades')
          .where('empresaId', isEqualTo: widget.job.empresaId)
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
          return Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              t.noActivitiesMessage,
              style: const TextStyle(color: Colors.black54),
            ),
          );
        }

        if (widget.role == 'PERF_TEC') {
          debugPrint('[TECHNICIAN_VIEW] _buildActivitiesTab:');
          debugPrint('  Total activities found: ${snapshot.data!.docs.length}');
        }

        final docs = snapshot.data!.docs;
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
          // Se ha eliminado el filtro por rol para que los técnicos puedan ver
          // todas las actividades del trabajo, igual que los administradores.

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

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredDocs.length,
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

            // Obtener nombre del técnico y cliente
            final tecnicoNombre =
                data['tecnicoNombre'] as String? ??
                data['empleadoNombre'] as String? ??
                t.unknownTechnicianLabel;
            final clienteIdActividad = data['clienteId'] as String? ?? '';

            // Resolver el nombre del cliente usando el ViewModel
            String clienteNombre = t.unspecifiedClientLabel;
            if (clienteIdActividad.isNotEmpty) {
              try {
                final clienteEncontrado = clientesVM.clientes.firstWhere(
                  (c) => c.id == clienteIdActividad,
                );
                clienteNombre = clienteEncontrado.nombre;
              } catch (_) {
                // Si no se encuentra en la lista cargada
                clienteNombre = t.clientWithIdLabel(clienteIdActividad);
              }
            }

            return ActivityItem(
              actividad: Actividad(
                id: doc.id,
                trabajoId: jobId,
                trabajoAsignadoId: '', // No relevante aquí
                clienteId: clienteIdActividad,
                empresaId: widget.job.empresaId,
                tecnicoId: '', // No relevante para visualización
                tecnicoNombre: tecnicoNombre,
                fechaActividad: fecha ?? DateTime.now(),
                descripcion: descripcion,
                horasTrabajadas: horas,
                materialesUsados:
                    null, // No se extrae en la consulta original, se asume null o habría que ajustar
                notas: notas,
                activo: true,
                creadoPor: '',
                actualizadoPor: '',
                fechaCreacion: fecha ?? DateTime.now(),
                fechaActualizacion: fecha ?? DateTime.now(),
              ),
              showClient: true,
              clienteNombre: clienteNombre,
            );
          },
        );
      },
    );
  }
}

class _ClientInfoModalContent extends StatefulWidget {
  final Cliente client;
  final List<Usuario> techs;
  final List<TrabajoAsignado> asigs;

  const _ClientInfoModalContent({
    required this.client,
    required this.techs,
    required this.asigs,
  });

  @override
  State<_ClientInfoModalContent> createState() =>
      _ClientInfoModalContentState();
}

class _ClientInfoModalContentState extends State<_ClientInfoModalContent> {
  Set<String> _selectedSegment = {'tecnicos'};

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.client.nombre,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 16,
                    right: 16,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${t.businessNamePrefix}${widget.client.razonSocial}',
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${t.contactPersonPrefix}${widget.client.personaContacto}',
                      ),
                      const SizedBox(height: 4),
                      Text('${t.emailPrefix}${widget.client.correo}'),
                      const SizedBox(height: 4),
                      Text('${t.phonePrefix}${widget.client.telefono}'),
                      const SizedBox(height: 4),
                      Text('${t.addressPrefix}${widget.client.direccion}'),
                      const SizedBox(height: 16),

                      // Mostrar fechas de la asignación si existen
                      if (widget.asigs.isNotEmpty) ...[
                        Builder(
                          builder: (context) {
                            final assign = widget.asigs.first;
                            final start = assign.fechaInicio;
                            final end = assign.fechaFin;
                            final next = assign.proximaFecha;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${t.periodPrefix}${start.day}/${start.month}/${start.year} - ${end.day}/${end.month}/${end.year}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (next != null)
                                  Text(
                                    '${t.nextDatePrefix}${next.day}/${next.month}/${next.year}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                const SizedBox(height: 16),
                              ],
                            );
                          },
                        ),
                      ],

                      // Segmented Button
                      Center(
                        child: SegmentedButton<String>(
                          segments: [
                            ButtonSegment<String>(
                              value: 'tecnicos',
                              label: Text('Técnicos'),
                              icon: Icon(Icons.people),
                            ),
                            ButtonSegment<String>(
                              value: 'mapa',
                              label: Text('Mapa'),
                              icon: Icon(Icons.map),
                            ),
                          ],
                          selected: _selectedSegment,
                          onSelectionChanged: (Set<String> newSelection) {
                            setState(() {
                              _selectedSegment = newSelection;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Contenido basado en la selección
                      if (_selectedSegment.contains('tecnicos')) ...[
                        Text(
                          'Técnicos asignados',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        _TechnicianSearchList(techs: widget.techs),
                      ] else ...[
                        // Enlace a Google Maps
                        if (widget.client.lat != null &&
                            widget.client.lng != null &&
                            (widget.client.lat != 0 || widget.client.lng != 0))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: InkWell(
                              onTap: () async {
                                final uri = Uri.parse(
                                  'https://www.google.com/maps/search/?api=1&query=${widget.client.lat},${widget.client.lng}',
                                );
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              },
                              child: Row(
                                children: [
                                  const Icon(Icons.map, color: Colors.blue, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    t.openInGoogleMaps,
                                    style: const TextStyle(
                                      color: Colors.blue,
                                      decoration: TextDecoration.underline,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // Mapa sin Card
                        ClienteMiniMapSection(
                          clienteId: widget.client.id,
                          useCard: false,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TechnicianSearchList extends StatefulWidget {
  final List<Usuario> techs;
  const _TechnicianSearchList({required this.techs});

  @override
  State<_TechnicianSearchList> createState() => _TechnicianSearchListState();
}

class _TechnicianSearchListState extends State<_TechnicianSearchList> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final filteredTechs = widget.techs
        .where((u) => u.nombre.toLowerCase().contains(search.toLowerCase()))
        .toList();

    return Column(
      children: [
        TextField(
          decoration: InputDecoration(
            labelText: t.searchTechnicianLabel,
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
          ),
          onChanged: (val) {
            setState(() {
              search = val;
            });
          },
        ),
        const SizedBox(height: 8),
        if (filteredTechs.isEmpty)
          Text(
            t.noTechniciansAssignedMessage,
            style: const TextStyle(color: Colors.black54),
          )
        else
          ...filteredTechs.map((tech) {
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
                        '${t.emailPrefix}${tech.email}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    if (tech.telefono.isNotEmpty)
                      Text(
                        '${t.phonePrefix}${tech.telefono}',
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

