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
import 'package:dropdown_search/dropdown_search.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:flutter/material.dart';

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
                      await asignadosVM.cargarTrabajosAsignados();
                      final trabajosVM = context.read<TrabajosViewModel>();
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              JobFormPage(job: job, role: widget.role),
                        ),
                      );
                      await trabajosVM.cargarTrabajos();
                      setState(() {});
                    },
                  ),
              ],
              bottom: TabBar(
                tabs: [
                  Tab(text: AppLocalizations.of(context)!.clientsTab),
                  Tab(text: AppLocalizations.of(context)!.activitiesTab),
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
    final clientesVM = context.read<ClientesViewModel>();
    final asignadosVM = context.read<TrabajosAsignadosViewModel>();

    // Variables de estado del diálogo
    Cliente? selectedClient = preselectedClient;
    if (assignment != null) {
      try {
        selectedClient = clientesVM.clientes.firstWhere(
          (c) => c.id == assignment.clienteId,
        );
      } catch (_) {}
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
              title: Text(
                assignment == null ? 'Asignar Cliente' : 'Editar Asignación',
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Selección de Cliente
                      if (assignment == null) ...[
                        DropdownSearch<Cliente>(
                          items: (String? filter, LoadProps? loadProps) =>
                              clientesVM.clientes,
                          itemAsString: (Cliente c) => c.nombre,
                          selectedItem: selectedClient,
                          popupProps: const PopupProps.menu(
                            showSearchBox: true,
                            searchFieldProps: TextFieldProps(
                              decoration: InputDecoration(
                                labelText: 'Buscar cliente',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          decoratorProps: const DropDownDecoratorProps(
                            decoration: InputDecoration(
                              labelText: 'Cliente',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          compareFn: (item, selectedItem) =>
                              item.id == selectedItem.id,
                          onChanged: (Cliente? data) {
                            setStateDialog(() {
                              selectedClient = data;
                            });
                          },
                        ),
                        const SizedBox(height: 16),
                      ] else ...[
                        Text(
                          'Cliente: ${selectedClient?.nombre ?? "Desconocido"}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Selección de Técnicos
                      Text(
                        'Técnicos',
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
                            decoratorProps: const DropDownDecoratorProps(
                              decoration: InputDecoration(
                                labelText: 'Seleccionar técnicos',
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

                      // Rango de Fechas
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Rango de fechas'),
                        subtitle: Text(
                          '${startDate?.day}/${startDate?.month}/${startDate?.year} - ${endDate?.day}/${endDate?.month}/${endDate?.year}',
                        ),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final results = await showCalendarDatePicker2Dialog(
                            context: context,
                            config: CalendarDatePicker2WithActionButtonsConfig(
                              calendarType: CalendarDatePicker2Type.range,
                            ),
                            dialogSize: const Size(325, 400),
                            value: [startDate, endDate],
                          );
                          if (results != null && results.length >= 2) {
                            setStateDialog(() {
                              startDate = results[0];
                              endDate = results[1];
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Opciones Cíclicas
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(AppLocalizations.of(context)!.cyclicalJobLabel),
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
                          decoration: const InputDecoration(
                            labelText: 'Frecuencia',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'mensual',
                              child: Text('Mensual'),
                            ),
                            DropdownMenuItem(
                              value: 'trimestral',
                              child: Text('Trimestral'),
                            ),
                            DropdownMenuItem(
                              value: 'semestral',
                              child: Text('Semestral'),
                            ),
                            DropdownMenuItem(
                              value: 'anual',
                              child: Text('Anual'),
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
                  child: Text(AppLocalizations.of(context)!.cancelButton),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (selectedClient == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Debe seleccionar un cliente'),
                        ),
                      );
                      return;
                    }

                    // Calcular próxima fecha si es cíclico
                    DateTime? nextDate;
                    if (isCyclic) {
                      final baseDate = DateTime.now();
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
                      }
                    }

                    if (assignment == null) {
                      // Crear nueva asignación
                      final newAssignment = TrabajoAsignado(
                        id: '', // Se genera en el backend o repositorio
                        trabajoId: widget.job.id,
                        tituloTrabajo: widget.job.titulo,
                        precioBase: widget.job.costo,
                        precioFinal: widget.job.costo,
                        clienteId: selectedClient!.id,
                        estado: 'Pendiente',
                        fechaInicio: startDate ?? DateTime.now(),
                        fechaFin: endDate ?? DateTime.now(),
                        proximaFecha: nextDate,
                        esCiclico: isCyclic,
                        frecuenciaCiclico: isCyclic ? frequency : null,
                        tecnicosAsignados: selectedTechIds,
                        empresaId: widget.job.empresaId,
                        activo: true,
                        fechaCreacion: DateTime.now(),
                        fechaActualizacion: DateTime.now(),
                        creadoPor: widget.userName, // O ID del usuario actual
                        actualizadoPor: widget.userName,
                      );
                      await asignadosVM.agregar(newAssignment);
                    } else {
                      // Actualizar asignación existente
                      final updatedAssignment = assignment.copyWith(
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
                    }

                    if (mounted) {
                      Navigator.of(context).pop();
                      // Recargar datos
                      asignadosVM.cargarTrabajosAsignados();
                    }
                  },
                  child: Text(AppLocalizations.of(context)!.saveButton),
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

  Widget _buildActivitiesList() {
    final jobId = widget.job.id;
    // Accedemos al ViewModel de clientes para resolver nombres a partir de IDs
    final clientesVM = context.read<ClientesViewModel>();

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
                'Técnico desconocido';
            final clienteIdActividad = data['clienteId'] as String? ?? '';

            // Resolver el nombre del cliente usando el ViewModel
            String clienteNombre = 'Cliente no especificado';
            if (clienteIdActividad.isNotEmpty) {
              try {
                final clienteEncontrado = clientesVM.clientes.firstWhere(
                  (c) => c.id == clienteIdActividad,
                );
                clienteNombre = clienteEncontrado.nombre;
              } catch (_) {
                // Si no se encuentra en la lista cargada
                clienteNombre = 'Cliente (ID: $clienteIdActividad)';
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

  // ---------------------------------------------------------------------------
  // FORMULARIO PARA AGREGAR ACTIVIDAD
  // ---------------------------------------------------------------------------

  /// Muestra un diálogo para agregar una nueva actividad asociada
  /// al trabajo actual.  A diferencia de la implementación
  /// anterior, esta versión delega el guardado en el
  /// [ActividadesViewModel], lo que asegura que se asignen los
  /// campos `empresaId`, `trabajoId` y `clienteId` correctamente y
  /// que el identificador del documento se genere siguiendo el
  /// formato `ACT_<trabajoAsignadoId|trabajoId>_<timestamp>`.  Los
  /// técnicos pueden registrar sus propias horas y notas.  Si el
  /// trabajo no tiene una asignación específica (por ejemplo, no
  /// existen asignaciones para el trabajo), la actividad se crea
  /// únicamente vinculada al `trabajoId` y `clienteId` del
  /// catálogo.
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
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: horasCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Horas trabajadas',
                    border: OutlineInputBorder(),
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
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: Text(AppLocalizations.of(context)!.cancelButton),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              child: Text(AppLocalizations.of(context)!.saveButton),
              onPressed: () async {
                final desc = descripcionCtrl.text.trim();
                final notas = notasCtrl.text.trim();
                final horasText = horasCtrl.text.trim();
                if (desc.isEmpty || horasText.isEmpty) {
                  // Requerir al menos descripción y horas.
                  return;
                }
                final horas = double.tryParse(horasText) ?? 0.0;
                // Obtener información del usuario actual desde el
                // UsuariosViewModel.  Se intenta buscar por nombre, si
                // no se encuentra se utiliza el nombre como id y
                // nombre.
                final usuariosVM = context.read<UsuariosViewModel>();
                String tecnicoId = widget.userName;
                String tecnicoNombre = widget.userName;
                try {
                  final usuario = usuariosVM.usuarios.firstWhere(
                    (u) =>
                        u.nombre == widget.userName || u.id == widget.userName,
                  );
                  tecnicoId = usuario.id;
                  tecnicoNombre = usuario.nombre;
                } catch (_) {
                  // Mantener valores por defecto.
                }
                // Construir la actividad.  Como no sabemos la
                // asignación específica, dejamos trabajoAsignadoId
                // vacío.  El repositorio generará el id basado en
                // trabajoAsignadoId; al estar vacío, incluirá solo el
                // timestamp.  Para mantener consistencia, aquí
                // generamos nosotros un id basado en trabajoId.
                final timestamp = DateTime.now().millisecondsSinceEpoch;
                final actividad = Actividad(
                  id: 'ACT_${widget.job.id}_$timestamp',
                  trabajoId: widget.job.id,
                  trabajoAsignadoId: '',
                  clienteId: widget.job.clienteId,
                  empresaId: widget.job.empresaId,
                  tecnicoId: tecnicoId,
                  tecnicoNombre: tecnicoNombre,
                  fechaActividad: DateTime.now(),
                  descripcion: desc,
                  horasTrabajadas: horas,
                  materialesUsados: null,
                  notas: notas,
                  activo: true,
                  creadoPor: tecnicoId,
                  actualizadoPor: tecnicoId,
                  fechaCreacion: DateTime.now(),
                  fechaActualizacion: DateTime.now(),
                );
                // Guardar la actividad en la base de datos a través
                // del view model.  Este método se encarga de
                // persistirla y recargar la lista de actividades
                // correspondiente si hubiera una asignación.
                final actividadesVM = context.read<ActividadesViewModel>();
                await actividadesVM.agregar(actividad);
                // No hay id de asignación, así que no actualizamos
                // TrabajosAsignadosViewModel.  Las métricas de horas
                // registradas se basarán únicamente en actividades
                // asociadas a asignaciones.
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
    // Obtener todas las asignaciones asociadas a este trabajo.
    var asignaciones = asignadosVM.trabajos.where((a) {
      final matchesId = a.trabajoId == widget.job.id || a.id == widget.job.id;
      final matchesTitle = a.tituloTrabajo == widget.job.titulo;
      return matchesId || matchesTitle;
    }).toList();
    // Si el usuario es técnico, filtrar sólo aquellas asignaciones en las
    // que participa.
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

    final allClients = items.map((e) => e['client'] as Cliente).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.role != 'PERF_TEC') ...[
          ElevatedButton.icon(
            onPressed: () => _showAssignClientDialog(),
            icon: const Icon(Icons.person_add),
            label: const Text('Asignar Cliente'),
          ),
          const SizedBox(height: 16),
        ],
        if (allClients.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('No hay clientes asignados a este trabajo.'),
          )
        else
          ...items.map((item) {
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
                    if (client.direccion.isNotEmpty == true)
                      Text(client.direccion),
                    if (isAssigned) ...[
                      const SizedBox(height: 4),
                      if (widget.role != 'PERF_TEC')
                        PopupMenuButton<String>(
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
                          tooltip: 'Cambiar estado',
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
                              await asignadosVM.cancelar(assign.id);
                            } else {
                              final updated = assign.copyWith(
                                estado: estadoFirestore,
                                fechaActualizacion: DateTime.now(),
                                actualizadoPor: '',
                              );
                              await asignadosVM.actualizar(updated);
                            }
                            await asignadosVM.cargarTrabajosAsignados();
                            await context
                                .read<TrabajosViewModel>()
                                .cargarTrabajos();
                            if (mounted) {
                              setState(() {});
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'Pendiente',
                              child: Text('Pendiente'),
                            ),
                            PopupMenuItem(
                              value: 'En progreso',
                              child: Text('En progreso'),
                            ),
                            PopupMenuItem(
                              value: 'Completo',
                              child: Text('Completo'),
                            ),
                            PopupMenuItem(
                              value: 'Cancelado',
                              child: Text('Cancelado'),
                            ),
                          ],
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
                    ],
                  ],
                ),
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
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.grey),
                        tooltip: 'Editar asignación',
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
      enableDrag: false,
      isDismissible: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        // Declarar el término de búsqueda fuera del StatefulBuilder para
        // que persista entre llamadas a setState.
        String search = '';
        return StatefulBuilder(
          builder: (context, setStateModal) {
            // Filtrar técnicos según el término de búsqueda actual.
            final List<Usuario> filteredTechs = techs
                .where(
                  (u) => u.nombre.toLowerCase().contains(search.toLowerCase()),
                )
                .toList();
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.85,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              client.nombre,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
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
                            bottom:
                                MediaQuery.of(context).viewInsets.bottom + 16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Razón social: ${client.razonSocial}'),
                              const SizedBox(height: 4),
                              Text(
                                'Persona de contacto: ${client.personaContacto}',
                              ),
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
                              // Sección de técnicos asignados con búsqueda.
                              Text(
                                'Técnicos asignados',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                decoration: const InputDecoration(
                                  labelText: 'Buscar técnico',
                                  prefixIcon: Icon(Icons.search),
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (val) {
                                  setStateModal(() {
                                    search = val;
                                  });
                                },
                              ),
                              const SizedBox(height: 8),
                              if (filteredTechs.isEmpty)
                                const Text(
                                  'No hay técnicos asignados',
                                  style: TextStyle(color: Colors.black54),
                                )
                              else
                                ...filteredTechs.map((tech) {
                                  return Card(
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: ListTile(
                                      leading: const Icon(Icons.person),
                                      title: Text(tech.nombre),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (tech.email.isNotEmpty)
                                            Text(
                                              'Correo: ${tech.email}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                              ),
                                            ),
                                          if (tech.telefono.isNotEmpty)
                                            Text(
                                              'Teléfono: ${tech.telefono}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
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
          AppLocalizations.of(context)!.activitiesSectionTitle,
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
