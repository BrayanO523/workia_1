import 'package:workia/models/usuario.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'package:workia/models/job.dart';
// Importar el modelo de TrabajoAsignado para poder crear instancias de
// asignaciones y utilizarlas como tipo genérico en mapas y listas.
import 'package:workia/models/trabajo_asignado.dart';
import 'package:workia/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:workia/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:workia/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:workia/presentation/viewmodels/usuarios_viewmodel.dart';
// Importar ViewModel y modelos para gestionar actividades.
import 'package:workia/presentation/viewmodels/actividades_viewmodel.dart';
import 'package:workia/models/actividad.dart';
import 'package:workia/models/cliente.dart';
import 'package:workia/widgets/cliente_mini_map_section.dart';
import 'package:workia/views/jobs/job_form_page.dart';
import 'package:workia/widgets/activity_item.dart';
import 'package:workia/l10n/app_localizations.dart';
import 'package:workia/widgets/activity_dialog.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:flutter/material.dart';
import 'package:workia/presentation/providers/user_session_provider.dart';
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
    if (widget.role == 'PERF_TEC') {}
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
                    tooltip: t.editJobTooltip,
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
                RefreshIndicator(
                  onRefresh: () async {
                    final clientesVM = context.read<ClientesViewModel>();
                    final asignadosVM = context
                        .read<TrabajosAsignadosViewModel>();
                    await Future.wait([
                      clientesVM.cargarClientes(widget.job.empresaId),
                      asignadosVM.cargarTrabajosAsignados(widget.job.empresaId),
                    ]);
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: _buildClientsTab(),
                  ),
                ),
                RefreshIndicator(
                  onRefresh: () async {
                    final actividadesVM = context.read<ActividadesViewModel>();
                    final usuariosVM = context.read<UsuariosViewModel>();
                    // No hay método específico para cargar todas las actividades de un trabajo
                    // directamente en el VM actual filtrado por trabajo,
                    // pero cargarUsuarios ayuda a refrescar nombres.
                    // La carga de actividades suele ser por asignación.
                    // Si se desea refrescar todo, habría que iterar asignaciones.
                    // Por ahora, refrescaremos usuarios y clientes.
                    // Si _buildActivitiesTab depende de asignaciones, recargar asignaciones tambien.
                    final asignadosVM = context
                        .read<TrabajosAsignadosViewModel>();
                    await Future.wait([
                      usuariosVM.cargarUsuarios(widget.job.empresaId),
                      asignadosVM.cargarTrabajosAsignados(widget.job.empresaId),
                      // Si hubiera un método para cargar actividades por trabajo, iría aquí.
                      // Actualmente se cargan bajo demanda o filtradas en memoria.
                    ]);
                    // Forzar setState para reconstruir la UI
                    if (context.mounted) setState(() {});
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: _buildActivitiesTab(),
                  ),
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
    final usuariosVM = context.read<UsuariosViewModel>();
    final asignadosVM = context.read<TrabajosAsignadosViewModel>();

    // Cargar datos necesarios
    await usuariosVM.cargarUsuarios(widget.job.empresaId);

    // Preparar listas de selección
    final clientes = clientesVM.clientes;
    final tecnicos = usuariosVM.usuarios
        .where((u) => u.perfilId == 'PERF_TEC')
        .toList();

    // Variables de estado
    List<Cliente> selectedClients = [];
    List<String> selectedTechIds = [];
    List<Cliente> availableClients = [];

    // Inicializar valores
    if (assignment != null) {
      // MODO EDICIÓN: Mostrar todos los clientes (o al menos el actual)
      availableClients = clientes;
      try {
        final client = clientes.firstWhere((c) => c.id == assignment.clienteId);
        selectedClients.add(client);
      } catch (_) {}
      selectedTechIds = List.from(assignment.tecnicosAsignados);
    } else {
      // MODO CREACIÓN: Filtrar clientes ya asignados
      final currentAssignments = asignadosVM.trabajos
          .where((a) => a.trabajoId == widget.job.id || a.id == widget.job.id)
          .toList();
      final assignedIds = currentAssignments.map((a) => a.clienteId).toSet();

      availableClients = clientes
          .where((c) => !assignedIds.contains(c.id))
          .toList();

      if (preselectedClient != null &&
          !assignedIds.contains(preselectedClient.id)) {
        selectedClients.add(preselectedClient);
      }
    }

    DateTime? startDate = assignment?.fechaInicio ?? DateTime.now();
    DateTime? endDate = assignment?.fechaFin; // Null inicial si no es edición

    bool isCyclic = assignment?.esCiclico ?? false;
    String frequency = assignment?.frecuenciaCiclico ?? 'mensual';

    final priceController = TextEditingController(
      text: assignment?.precioFinal.toString() ?? '',
    );

    // Helper para formatear fecha
    String _formatDate(DateTime date) {
      return '${date.day}/${date.month}/${date.year}';
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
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
                    children: [
                      // Selección de Clientes
                      if (assignment == null)
                        // MODO CREACIÓN: Multi Selección
                        DropdownSearch<Cliente>.multiSelection(
                          items: (String? filter, LoadProps? props) =>
                              availableClients,
                          itemAsString: (Cliente c) => c.nombre,
                          selectedItems: selectedClients,
                          popupProps: PopupPropsMultiSelection.menu(
                            showSearchBox: true,
                            searchFieldProps: TextFieldProps(
                              decoration: InputDecoration(
                                labelText: t.searchClientsLabel,
                              ),
                            ),
                          ),
                          decoratorProps: DropDownDecoratorProps(
                            decoration: InputDecoration(
                              labelText: t.clientsTab,
                            ),
                          ),
                          compareFn: (item, selectedItem) =>
                              item.id == selectedItem.id,
                          onChanged: (List<Cliente> data) {
                            setStateDialog(() {
                              selectedClients = data;
                            });
                          },
                        )
                      else
                        // MODO EDICIÓN: Selección Simple
                        DropdownSearch<Cliente>(
                          items: (String? filter, LoadProps? props) =>
                              availableClients,
                          itemAsString: (Cliente c) => c.nombre,
                          selectedItem: selectedClients.isNotEmpty
                              ? selectedClients.first
                              : null,
                          popupProps: PopupProps.menu(
                            showSearchBox: true,
                            searchFieldProps: TextFieldProps(
                              decoration: InputDecoration(
                                labelText: t.searchClientsLabel,
                              ),
                            ),
                          ),
                          decoratorProps: DropDownDecoratorProps(
                            decoration: InputDecoration(
                              labelText: t.clientsTab,
                            ),
                          ),
                          compareFn: (item, selectedItem) =>
                              item.id == selectedItem.id,
                          onChanged: (Cliente? data) {
                            setStateDialog(() {
                              selectedClients = data != null ? [data] : [];
                            });
                          },
                        ),
                      const SizedBox(height: 12),

                      // Selección de Técnicos (Multi Selection)
                      DropdownSearch<Usuario>.multiSelection(
                        items: (String? filter, LoadProps? props) => tecnicos,
                        itemAsString: (Usuario u) => u.nombre,
                        selectedItems: tecnicos
                            .where((t) => selectedTechIds.contains(t.id))
                            .toList(),
                        popupProps: const PopupPropsMultiSelection.menu(
                          showSearchBox: true,
                        ),
                        decoratorProps: DropDownDecoratorProps(
                          decoration: InputDecoration(
                            labelText: t.selectTechniciansLabel,
                          ),
                        ),
                        compareFn: (item, selectedItem) =>
                            item.id == selectedItem.id,
                        onChanged: (List<Usuario> data) {
                          setStateDialog(() {
                            selectedTechIds = data.map((u) => u.id).toList();
                          });
                        },
                      ),
                      const SizedBox(height: 12),

                      // Campo de precio final
                      TextField(
                        controller: priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: t.finalPriceLabel,
                          hintText: t.emptyForBasePriceHint,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),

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
                      const SizedBox(height: 12),

                      // Selección de rango de fechas o fecha única
                      ElevatedButton(
                        onPressed: () async {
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
                        child: Text(
                          isCyclic
                              ? (startDate != null
                                    ? '${t.startDateLabel} ${_formatDate(startDate!)}'
                                    : t.selectStartDateLabel)
                              : (startDate != null && endDate != null
                                    ? '${t.rangeLabel}: ${_formatDate(startDate!)} - ${_formatDate(endDate!)}'
                                    : t.selectDateRangeButton),
                        ),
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

                    // Validaciones de fecha
                    if (startDate == null || (!isCyclic && endDate == null)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isCyclic
                                ? 'Seleccione una fecha de inicio'
                                : 'Seleccione un rango de fechas',
                          ),
                        ),
                      );
                      return;
                    }

                    // Calcular fechas
                    final inicio = DateTime(
                      startDate!.year,
                      startDate!.month,
                      startDate!.day,
                      12,
                    );
                    final fin = DateTime(
                      (isCyclic ? startDate! : endDate!).year,
                      (isCyclic ? startDate! : endDate!).month,
                      (isCyclic ? startDate! : endDate!).day,
                      12,
                    );

                    DateTime? proxima;
                    if (isCyclic) {
                      switch (frequency) {
                        case 'mensual':
                          proxima = DateTime(
                            inicio.year,
                            inicio.month + 1,
                            inicio.day,
                            12,
                          );
                          break;
                        case 'trimestral':
                          proxima = DateTime(
                            inicio.year,
                            inicio.month + 3,
                            inicio.day,
                            12,
                          );
                          break;
                        case 'semestral':
                          proxima = DateTime(
                            inicio.year,
                            inicio.month + 6,
                            inicio.day,
                            12,
                          );
                          break;
                        case 'anual':
                          proxima = DateTime(
                            inicio.year + 1,
                            inicio.month,
                            inicio.day,
                            12,
                          );
                          break;
                        default:
                          proxima = DateTime(
                            inicio.year,
                            inicio.month + 1,
                            inicio.day,
                            12,
                          );
                      }
                    }

                    // Determinar precio manual
                    double? manualPrice;
                    final txt = priceController.text.trim();
                    if (txt.isNotEmpty) {
                      manualPrice = double.tryParse(txt);
                    }

                    int processedCount = 0;
                    final currentAssignments = asignadosVM.trabajos
                        .where((a) => a.trabajoId == widget.job.id)
                        .toList();

                    // Procesar asignaciones
                    for (final client in selectedClients) {
                      TrabajoAsignado? existingAssignment;
                      try {
                        existingAssignment = currentAssignments.firstWhere(
                          (a) => a.clienteId == client.id,
                        );
                      } catch (_) {}

                      final finalPrice = manualPrice ?? widget.job.costo;

                      if (existingAssignment != null) {
                        // Actualizar
                        final updated = existingAssignment.copyWith(
                          fechaInicio: inicio,
                          fechaFin: fin,
                          esCiclico: isCyclic,
                          frecuenciaCiclico: isCyclic ? frequency : null,
                          proximaFecha: proxima,
                          tecnicosAsignados: selectedTechIds,
                          precioFinal: finalPrice,
                          fechaActualizacion: DateTime.now(),
                          actualizadoPor: widget.userName,
                        );
                        await asignadosVM.actualizar(updated);
                      } else {
                        // Crear nuevo
                        final newAssignment = TrabajoAsignado(
                          id: '',
                          trabajoId: widget.job.id,
                          tituloTrabajo: widget.job.titulo,
                          precioBase: widget.job.costo,
                          precioFinal: finalPrice,
                          clienteId: client.id,
                          estado: 'EN ESPERA',
                          fechaInicio: inicio,
                          fechaFin: fin,
                          proximaFecha: proxima,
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

    for (final id in clientIds) {
      // Evitar duplicados verificando si ya fue agregado
      if (addedClientIds.contains(id)) {
        // Skipping duplicate

        continue;
      }

      try {
        final cliente = clientesVM.clientes.firstWhere((c) => c.id == id);
        availableClients.add(cliente);
        addedClientIds.add(id);
        addedClientNames.add(cliente.nombre.toLowerCase());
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
        } else {}
      }
    }

    // Intentar resolver trabajoAsignadoId inicial si hay un cliente definido en el trabajo
    String initialAssignmentId = '';
    if (widget.job.clienteId.isNotEmpty) {
      try {
        final asig = asignaciones.firstWhere(
          (a) => a.clienteId == widget.job.clienteId,
        );
        initialAssignmentId = asig.id;
      } catch (_) {}
    }

    showDialog(
      context: context,
      builder: (context) {
        return ActivityDialog(
          trabajoId: widget.job.id,
          trabajoAsignadoId: initialAssignmentId,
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

    if (widget.role == 'PERF_TEC') {}

    // Determinar la mejor asignación (según estado) por cada cliente.
    final Map<String, TrabajoAsignado> bestByClient = {};
    final Map<String, int> rankingIndexByClient = {};

    int _indexOfStatus(String status) {
      final normalized = status.replaceAll('_', ' ').toLowerCase();
      switch (normalized) {
        case 'iniciado':
        case 'en progreso': // Legacy
          return 0;
        case 'en espera':
        case 'pendiente': // Legacy
          return 1;
        case 'finalizado':
        case 'completo': // Legacy
          return 2;
        case 'cerrado':
          return 3;
        case 'cancelado':
          return 4;
        default:
          return 5;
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
          estado: 'EN ESPERA',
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
        rankingIndexByClient[resolvedId] = _indexOfStatus('EN ESPERA');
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

                          isDense: true,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'Todos',
                            child: Text(t.allOption),
                          ),
                          DropdownMenuItem(
                            value: 'EN ESPERA',
                            child: Text(t.jobStatusOnHold),
                          ),
                          DropdownMenuItem(
                            value: 'INICIADO',
                            child: Text(t.jobStatusStarted),
                          ),
                          DropdownMenuItem(
                            value: 'FINALIZADO',
                            child: Text(t.jobStatusFinished),
                          ),
                          DropdownMenuItem(
                            value: 'CERRADO',
                            child: Text(t.jobStatusClosed),
                          ),
                          DropdownMenuItem(
                            value: 'CANCELADO',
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
            final assignment = item['assignment'] as TrabajoAsignado;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 2,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: InkWell(
                onTap: () => _showClientInfoModal(client),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Theme.of(context).primaryColor,
                        child: Text(
                          client.nombre.isNotEmpty
                              ? client.nombre[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              client.nombre,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            if (client.telefono.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                client.telefono,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context).primaryColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                            const SizedBox(height: 2),
                            Text(
                              '${assignment.fechaInicio.day}/${assignment.fechaInicio.month}/${assignment.fechaInicio.year} - ${assignment.fechaFin.day}/${assignment.fechaFin.month}/${assignment.fechaFin.year}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.black54,
                              ),
                            ),
                            if (assignment.proximaFecha != null)
                              Text(
                                'Próxima: ${assignment.proximaFecha!.day}/${assignment.proximaFecha!.month}/${assignment.proximaFecha!.year}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (widget.role == 'PERF_TEC')
                        _buildTechnicianStatusAction(context, assignment)
                      else
                        // Menú desplegable para otros roles
                        PopupMenuButton<String>(
                          initialValue: assignment.estado,
                          onSelected: (String newStatus) {
                            if (newStatus != assignment.estado) {
                              final updatedAssignment = assignment.copyWith(
                                estado: newStatus,
                              );
                              context
                                  .read<TrabajosAsignadosViewModel>()
                                  .actualizar(updatedAssignment);
                            }
                          },
                          itemBuilder: (BuildContext context) =>
                              <PopupMenuEntry<String>>[
                                PopupMenuItem<String>(
                                  value: 'EN ESPERA',
                                  child: Text(
                                    t.jobStatusOnHold,
                                    style: TextStyle(
                                      color: _getStatusColor('EN ESPERA'),
                                    ),
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'INICIADO',
                                  child: Text(
                                    t.jobStatusStarted,
                                    style: TextStyle(
                                      color: _getStatusColor('INICIADO'),
                                    ),
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'FINALIZADO',
                                  child: Text(
                                    t.jobStatusFinished,
                                    style: TextStyle(
                                      color: _getStatusColor('FINALIZADO'),
                                    ),
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'CERRADO',
                                  child: Text(
                                    t.jobStatusClosed,
                                    style: TextStyle(
                                      color: _getStatusColor('CERRADO'),
                                    ),
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'CANCELADO',
                                  child: Text(
                                    t.jobStatusCancelled,
                                    style: TextStyle(
                                      color: _getStatusColor('CANCELADO'),
                                    ),
                                  ),
                                ),
                              ],
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                assignment.estado.replaceAll('_', ' '),
                                style: TextStyle(
                                  color: _getStatusColor(assignment.estado),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              Icon(
                                Icons.arrow_drop_down,
                                color: _getStatusColor(assignment.estado),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(width: 8),
                      if (widget.role != 'PERF_TEC')
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () =>
                              _showAssignClientDialog(assignment: assignment),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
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
  Widget _buildTechnicianStatusAction(
    BuildContext context,
    TrabajoAsignado assignment,
  ) {
    final t = AppLocalizations.of(context)!;
    final normalized = assignment.estado.replaceAll('_', ' ').toLowerCase();

    if (normalized == 'en espera' || normalized == 'pendiente') {
      return ElevatedButton.icon(
        onPressed: () {
          final updated = assignment.copyWith(estado: 'INICIADO');
          context.read<TrabajosAsignadosViewModel>().actualizar(updated);
        },
        icon: const Icon(Icons.play_arrow, size: 16),
        label: Text(t.startButton), // INICIAR
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      );
    } else if (normalized == 'iniciado' || normalized == 'en progreso') {
      return ElevatedButton.icon(
        onPressed: () {
          final updated = assignment.copyWith(estado: 'FINALIZADO');
          context.read<TrabajosAsignadosViewModel>().actualizar(updated);
        },
        icon: const Icon(Icons.check, size: 16),
        label: Text(t.finishButton), // FINALIZAR
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      );
    } else {
      // Finalizado or Closed
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _getStatusColor(assignment.estado).withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _getStatusColor(assignment.estado)),
        ),
        child: Text(
          assignment.estado.toUpperCase(),
          style: TextStyle(
            color: _getStatusColor(assignment.estado),
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      );
    }
  }

  Color _getStatusColor(String status) {
    final e = status.replaceAll('_', ' ').toLowerCase();
    final scheme = Theme.of(context).colorScheme;
    switch (e) {
      case 'en espera':
      case 'pendiente':
        return scheme.primary.withOpacity(0.5); // Blue-ish implies waiting
      case 'iniciado':
      case 'en progreso':
        return Colors.orange;
      case 'finalizado':
      case 'completo':
        return Colors.green;
      case 'cerrado':
        return Colors.grey.shade700;
      case 'cancelado':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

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
              actividad: Actividad.fromJson({
                ...data,
                'id': doc.id,
                'trabajoId': jobId,
                'clienteId': clienteIdActividad,
                'tecnicoNombre': tecnicoNombre,
                'fechaActividad': fecha ?? DateTime.now(),
                'fechaCreacion': fecha ?? DateTime.now(),
                'fechaActualizacion': fecha ?? DateTime.now(),
              }),
              showClient: true,
              clienteNombre: clienteNombre,
              onEdit: () {
                // Determine client object for pre-filling
                Cliente? clienteObj;
                try {
                  clienteObj = clientesVM.clientes.firstWhere(
                    (c) => c.id == clienteIdActividad,
                  );
                } catch (_) {}

                showDialog(
                  context: context,
                  builder: (context) {
                    return ActivityDialog(
                      trabajoId: jobId,
                      trabajoAsignadoId: data['trabajoAsignadoId'] ?? '',
                      clienteId: clienteIdActividad,
                      empresaId: widget.job.empresaId,
                      userId: widget.userName,
                      userName: widget.userName,
                      existingActivity: Actividad.fromJson({
                        ...data,
                        'id': doc.id,
                        'fechaActividad': fecha ?? DateTime.now(),
                        'fechaCreacion': fecha,
                        'fechaActualizacion': DateTime.now(),
                      }),
                      availableClients: clienteObj != null
                          ? [clienteObj]
                          : null,
                    );
                  },
                );
              },
              onDelete: () {
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: Text(t.confirmDeleteTitle),
                      content: Text(t.confirmDeleteActivityMessage),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(t.cancelButton),
                        ),
                        TextButton(
                          onPressed: () {
                            context.read<ActividadesViewModel>().eliminar(
                              doc.id,
                              data['trabajoAsignadoId'] ?? '',
                              widget.job.empresaId,
                              context.read<UserSessionProvider>().userId,
                            );
                            Navigator.pop(context);
                          },
                          child: Text(
                            t.deleteButton,
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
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
                              label: Text(t.techniciansLabel),
                              icon: Icon(Icons.people),
                            ),
                            ButtonSegment<String>(
                              value: 'mapa',
                              label: Text(t.mapTabLabel),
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
                          t.assignedTechniciansLabel,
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
                                  Icon(Icons.map, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    t.openInGoogleMaps,
                                    style: TextStyle(
                                      color: Theme.of(context).primaryColor,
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
