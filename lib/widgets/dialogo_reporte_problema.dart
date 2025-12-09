import 'package:flutter/material.dart';

import '../models/problem.dart';
import '../models/job.dart';
import '../models/gasto.dart';
import '../models/trabajo_asignado.dart';
// Importar provider y ViewModel para obtener asignaciones cuando no se
// proporcionan explícitamente desde la llamada.  Esto permite que el
// diálogo muestre trabajos asignados disponibles sin depender de la
// pantalla que lo invoque.
import 'package:provider/provider.dart';
import 'package:workia/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:workia/l10n/app_localizations.dart';
import 'package:workia/presentation/viewmodels/trabajos_viewmodel.dart';
import '../presentation/providers/user_session_provider.dart';
import '../presentation/viewmodels/usuarios_viewmodel.dart';
import '../presentation/viewmodels/clientes_viewmodel.dart';

/// Diálogo reutilizable para reportar un nuevo problema.
///
/// Este widget puede mostrarse en forma de bottom sheet o diálogo
/// modal para capturar la información necesaria para crear un
/// [Problema].  Permite especificar un título y una descripción,
/// así como asociar opcionalmente el problema a un trabajo o un
/// gasto.  También se pueden introducir una dirección y la ruta
/// de una imagen.  El tipo de referencia predeterminado se
/// determina a partir del rol del usuario, pero puede
/// personalizarse pasando una lista de tipos soportados.
///
/// Una vez que el usuario confirma, el callback [onSave] se
/// ejecuta con la instancia de [Problema] recién creada.  Si el
/// usuario cancela, se invoca [onCancel] si se proporciona.
class DialogoReporteProblema extends StatefulWidget {
  const DialogoReporteProblema({
    super.key,
    required this.userName,
    required this.role,
    required this.onSave,
    this.onCancel,
    this.jobs = const [],
    this.gastos = const [],
    this.allowedTipos,
    this.trabajosAsignados = const [],
    this.problema,
  });

  /// Nombre del usuario que reporta el problema.
  final String userName;

  /// Rol del usuario que reporta el problema.
  final String role;

  /// Lista de trabajos disponibles para asociar.
  final List<Job> jobs;

  /// Lista de gastos disponibles para asociar.
  final List<Gasto> gastos;

  /// Lista de asignaciones de trabajo disponibles para asociar.  Cada
  /// asignación representa un trabajo concreto para un cliente con
  /// técnicos específicos.  Si se proporciona, esta lista tendrá
  /// prioridad sobre [jobs] al seleccionar un trabajo para el problema.
  final List<TrabajoAsignado> trabajosAsignados;

  /// Tipos de referencia permitidos.
  final List<String>? allowedTipos;

  /// Problema existente para editar (opcional).
  final Problema? problema;

  /// Callback que se ejecuta cuando el usuario confirma.
  final void Function(Problema) onSave;

  /// Callback opcional para cuando el usuario cancela.
  final VoidCallback? onCancel;

  @override
  State<DialogoReporteProblema> createState() => _DialogoReporteProblemaState();
}

class _DialogoReporteProblemaState extends State<DialogoReporteProblema> {
  final _titleController = TextEditingController();
  final _detailsController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late String _selectedTipo;
  String? _selectedRefId;

  // Campos para edición avanzada (Admin)
  String? _selectedReporterId;
  String? _selectedResolverId;

  @override
  void initState() {
    super.initState();
    // Establecer tipo predeterminado según el rol o allowedTipos.
    _selectedTipo = _getDefaultTipo();

    // Si estamos editando, pre-llenar datos
    if (widget.problema != null) {
      _titleController.text = widget.problema!.titulo;
      _detailsController.text = widget.problema!.descripcion;
      _selectedTipo = widget.problema!.referenciaTipo;
      _selectedRefId = widget.problema!.referenciaId;
      _selectedReporterId = widget.problema!.reportadoPorId;
      _selectedResolverId = widget.problema!.resueltoPorId;
    } else {
      // Si es nuevo, el reportante es el usuario actual
      final userId = context.read<UserSessionProvider>().userId;
      _selectedReporterId = userId;
    }

    // Si es Admin, asegurar que las asignaciones estén cargadas
    if (widget.role == 'PERF_ADMIN') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final empresaId = context.read<UserSessionProvider>().empresaId;
        context.read<TrabajosAsignadosViewModel>().cargarTrabajosAsignados(
          empresaId,
        );
        context.read<UsuariosViewModel>().cargarUsuarios(empresaId);
        context.read<ClientesViewModel>().cargarClientes(empresaId);
      });
    }
  }

  String _getDefaultTipo() {
    // Si se pasan tipos permitidos, usar el primero.
    if (widget.allowedTipos != null && widget.allowedTipos!.isNotEmpty) {
      return widget.allowedTipos!.first;
    }
    // Determinar tipo por rol.
    if (widget.role == 'PERF_TEC' || widget.role == 'PERF_ADMIN') {
      return 'Trabajo';
    } else if (widget.role == 'PERF_FIN') {
      return 'Gasto';
    }
    return 'Otro';
  }

  String _formatRole(String role) {
    switch (role) {
      case 'PERF_ADMIN':
        return AppLocalizations.of(context)!.adminRole;
      case 'PERF_TEC':
        return AppLocalizations.of(context)!.technicianRole;
      case 'PERF_FIN':
        return AppLocalizations.of(context)!.financeRole;
      default:
        return role;
    }
  }

  List<DropdownMenuItem<String>> _buildRefItems(BuildContext context) {
    if (_selectedTipo == 'Trabajo') {
      // Determinar la lista de asignaciones disponibles.
      List<TrabajoAsignado> asignaciones = widget.trabajosAsignados;

      // Intentar cargar asignaciones si la lista inicial está vacía o es admin.
      // Modificado: Ahora también intentamos cargar para PERF_TEC si está vacío,
      // para luego aplicar el filtro sobre esos datos cargados.
      if (widget.role == 'PERF_ADMIN' || asignaciones.isEmpty) {
        try {
          // Usamos el VM que se pasa como argumento (obtenido via watch en build)
          final vm = context.watch<TrabajosAsignadosViewModel>();
          asignaciones = vm.trabajos;
        } catch (_) {
          // Mantener la lista actual si falla
        }
      }

      // Filtrar trabajos si es técnico (SIEMPRE aplicar este filtro)
      if (widget.role == 'PERF_TEC') {
        final userId = context.read<UserSessionProvider>().userId;
        if (userId.isNotEmpty) {
          asignaciones = asignaciones
              .where((a) => a.tecnicosAsignados.contains(userId))
              .toList();
        } else {
          // Si no hay ID de usuario, por seguridad no mostrar nada
          asignaciones = [];
        }
      }

      if (asignaciones.isNotEmpty) {
        final mainItems = asignaciones.map((a) {
          String titulo = a.tituloTrabajo;
          if (titulo.isEmpty) {
            // Intentar buscar el título en la lista de trabajos genéricos
            try {
              final job = widget.jobs.firstWhere((j) => j.id == a.trabajoId);
              titulo = job.titulo;
            } catch (_) {
              titulo = a.trabajoId;
            }
          }

          // Resolver nombre del cliente
          String clientName = 'Cliente desconocido';
          try {
            final clientesVM = context.read<ClientesViewModel>();
            final cliente = clientesVM.clientes.firstWhere(
              (c) => c.id == a.clienteId,
            );
            clientName = cliente.nombre;
          } catch (_) {}

          return DropdownMenuItem(
            value: a.id,
            child: Text(
              '$titulo - $clientName',
              overflow: TextOverflow.visible,
              softWrap: true,
            ),
          );
        }).toList();

        // PROTECCION CONTRA CRASH: Asegurar que _selectedRefId esté en la lista si es asignación
        if (_selectedRefId != null && _selectedRefId!.isNotEmpty) {
          final exists = mainItems.any((item) => item.value == _selectedRefId);
          if (!exists) {
            // Construir item fallback
            String label = 'Asignación Pasada/Borrada';
            // Intentar Smart Parse
            if (_selectedRefId!.startsWith('ASIG_')) {
              final parts = _selectedRefId!.split('__');
              if (parts.isNotEmpty && parts[0].length > 5) {
                final jobId = parts[0].substring(5);
                try {
                  final job = widget.jobs.firstWhere((j) => j.id == jobId);
                  label = job.titulo;
                } catch (_) {
                  label = 'Trabajo ID: $jobId';
                }
              }
            } else {
              // Si no es ASIG, puede ser un ID de trabajo directo (caso Admin/Legacy)
              try {
                final job = widget.jobs.firstWhere(
                  (j) => j.id == _selectedRefId,
                );
                label = job.titulo;
              } catch (_) {
                // Mantener default
              }
            }

            mainItems.add(
              DropdownMenuItem(
                value: _selectedRefId,
                child: Text(
                  label,
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
              ),
            );
          }
        }
        return mainItems;
      }

      // IMPORTANTE: Si es técnico y la lista de asignaciones (filtrada) está vacía,
      // mostrar un mensaje indicando que no hay trabajos asignados.
      if (widget.role == 'PERF_TEC') {
        return [
          const DropdownMenuItem(
            value: '__NONE__',
            enabled: false,
            child: Text('No hay trabajos asignados'),
          ),
        ];
      }

      // Fallback: utilizar trabajos del catálogo (SOLO si NO es técnico)
      List<Job> genericJobs = widget.jobs;
      if (genericJobs.isEmpty) {
        try {
          final vm = context.read<TrabajosViewModel>();
          genericJobs = vm.trabajos;
        } catch (_) {
          // Ignorar
        }
      }

      final finalItems = genericJobs
          .map(
            (t) => DropdownMenuItem(
              value: t.id,
              child: Text(
                t.titulo,
                overflow: TextOverflow.visible,
                softWrap: true,
              ),
            ),
          )
          .toList();

      // PROTECCION CONTRA CRASH: Asegurar que _selectedRefId esté en la lista
      if (_selectedRefId != null && _selectedRefId!.isNotEmpty) {
        final exists = finalItems.any((item) => item.value == _selectedRefId);
        if (!exists) {
          String label = 'ID: $_selectedRefId';
          // Intentar encontrar nombre job
          try {
            final job = widget.jobs.firstWhere((j) => j.id == _selectedRefId);
            label = '${job.titulo} (No listado)';
          } catch (_) {}

          finalItems.add(
            DropdownMenuItem(
              value: _selectedRefId,
              child: Text(label, style: const TextStyle(color: Colors.red)),
            ),
          );
        }
      }
      return finalItems;
    } else if (_selectedTipo == 'Gasto') {
      return widget.gastos
          .map(
            (g) => DropdownMenuItem(
              value: g.id,
              child: Text('Gasto \$${g.monto.toStringAsFixed(2)}'),
            ),
          )
          .toList();
    }
    return [];
  }

  void _onGuardar() {
    final title = _titleController.text.trim();
    final details = _detailsController.text.trim();

    if (title.isEmpty || details.isEmpty) {
      // Campos obligatorios
      return;
    }

    // VALIDACION: Usar Form Key
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Construir la instancia de Problema.
    String trabajoAsignadoId = '';
    String trabajoId = '';
    String clienteId = '';
    if (_selectedTipo == 'Trabajo' && _selectedRefId != null) {
      TrabajoAsignado? asig;
      try {
        asig = widget.trabajosAsignados.firstWhere(
          (a) => a.id == _selectedRefId,
        );
      } catch (_) {
        // Assignment not found
        asig = null;
      }
      if (asig != null) {
        trabajoAsignadoId = asig.id;
        trabajoId = asig.trabajoId;
        clienteId = asig.clienteId;
      }
    } else if (_selectedTipo == 'Gasto' && _selectedRefId != null) {
      Gasto? gasto;
      try {
        gasto = widget.gastos.firstWhere((g) => g.id == _selectedRefId);
      } catch (_) {
        // Expense not found
        gasto = null;
      }
      if (gasto != null) {
        trabajoAsignadoId = gasto.trabajoAsignadoId;
        trabajoId = gasto.trabajoId;
        clienteId = gasto.clienteId;
      }
    }
    // Obtener ID de usuario actual (reportante por defecto)
    final userId = context.read<UserSessionProvider>().userId;

    // Usar los IDs seleccionados si existen (Admin), sino usar el actual
    final reportadoPor = _selectedReporterId ?? userId;
    final resueltoPor = _selectedResolverId ?? '';
    final estado = resueltoPor.isNotEmpty ? 'resuelto' : 'pendiente';

    // Buscar nombre y rol del reportante seleccionado para campos transitorios
    String nombreReportante = widget.userName;
    String rolReportante = widget.role;
    if (reportadoPor != userId) {
      try {
        final u = context.read<UsuariosViewModel>().usuarios.firstWhere(
          (u) => u.id == reportadoPor,
        );
        nombreReportante = u.nombre;
        rolReportante = u.perfilId;
        nombreReportante = u.nombre;
        rolReportante = u.perfilId;
      } catch (_) {
        // User not found
      }
    }

    final problema = widget.problema != null
        ? widget.problema!.copyWith(
            titulo: title,
            descripcion: details,

            referenciaTipo: _selectedTipo,
            referenciaId: _selectedTipo == 'Otro' ? null : _selectedRefId,
            trabajoAsignadoId: trabajoAsignadoId,
            trabajoId: trabajoId,
            clienteId: clienteId,
            actualizadoPorId: userId,
            reportadoPorId: reportadoPor,
            resueltoPorId: resueltoPor,
            estado: widget.problema!.resuelto ? 'resuelto' : estado,
          )
        : Problema(
            titulo: title,
            descripcion: details,
            reportadoPorId: reportadoPor,
            rolReportante: rolReportante,
            nombreReportante: nombreReportante,

            referenciaTipo: _selectedTipo,
            referenciaId: _selectedTipo == 'Otro' ? null : _selectedRefId,
            trabajoAsignadoId: trabajoAsignadoId,
            trabajoId: trabajoId,
            clienteId: clienteId,
            creadoPorId: userId,
            actualizadoPorId: userId,
            estado: estado,
            resueltoPorId: resueltoPor,
          );
    widget.onSave(problema);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    // Construir el contenido principal del diálogo en un método para
    // simplificar la estructura.
    Widget _buildContent(BuildContext context) {
      return SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.titleLabel,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _detailsController,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(
                      context,
                    )!.problemDetailsLabel,
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                if ((widget.allowedTipos ?? [_selectedTipo]).length > 1)
                  DropdownButtonFormField<String>(
                    initialValue: _selectedTipo,
                    menuMaxHeight: 300,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(
                        context,
                      )!.referenceTypeLabel,
                    ),
                    items: (widget.allowedTipos ?? ['Trabajo', 'Gasto', 'Otro'])
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _selectedTipo = val;
                        _selectedRefId = null;
                      });
                    },
                  )
                else
                  Text(
                    '${AppLocalizations.of(context)!.referenceTypePrefix}$_selectedTipo',
                  ),
                const SizedBox(height: 8),
                if (_selectedTipo != 'Otro')
                  DropdownButtonFormField<String>(
                    initialValue: _selectedRefId,
                    isExpanded: true,
                    itemHeight: null,
                    menuMaxHeight: 300,
                    decoration: InputDecoration(
                      labelText: _selectedTipo == 'Trabajo'
                          ? (widget.trabajosAsignados.isNotEmpty
                                ? AppLocalizations.of(
                                    context,
                                  )!.selectAssignmentLabel
                                : AppLocalizations.of(context)!.selectJobLabel)
                          : AppLocalizations.of(context)!.selectExpenseLabel,
                    ),
                    items: _buildRefItems(context),
                    selectedItemBuilder: (BuildContext context) {
                      final items = _buildRefItems(context);
                      return items.map<Widget>((item) {
                        return Text(
                          (item.child as Text).data ?? '',
                          overflow: TextOverflow.ellipsis,
                          softWrap: true,
                          maxLines: 2,
                        );
                      }).toList();
                    },
                    onChanged: (val) {
                      setState(() {
                        _selectedRefId = val;
                      });
                    },
                    validator: (value) {
                      if (_selectedTipo == 'Trabajo' &&
                          (value == null || value.isEmpty)) {
                        return AppLocalizations.of(context)!.mustSelectJobError;
                      }
                      return null;
                    },
                  ),

                const SizedBox(height: 8),
                const SizedBox(height: 12),
                if (widget.role == 'PERF_ADMIN') ...[
                  ExpansionTile(
                    title: Text(
                      AppLocalizations.of(context)!.responsibleManagementTitle,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          children: [
                            Consumer<UsuariosViewModel>(
                              builder: (context, usuariosVM, child) {
                                return DropdownButtonFormField<String>(
                                  initialValue: _selectedReporterId,
                                  menuMaxHeight: 300,
                                  decoration: InputDecoration(
                                    labelText: AppLocalizations.of(
                                      context,
                                    )!.reportedByLabel,
                                  ),
                                  items: usuariosVM.usuarios.map((u) {
                                    return DropdownMenuItem(
                                      value: u.id,
                                      child: Text(
                                        '${u.nombre} (${_formatRole(u.perfilId)})',
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    setState(() {
                                      _selectedReporterId = val;
                                    });
                                  },
                                );
                              },
                            ),
                            const SizedBox(height: 8),
                            Consumer<UsuariosViewModel>(
                              builder: (context, usuariosVM, child) {
                                return DropdownButtonFormField<String>(
                                  initialValue:
                                      _selectedResolverId != null &&
                                          _selectedResolverId!.isNotEmpty
                                      ? _selectedResolverId
                                      : null,
                                  menuMaxHeight: 300,
                                  decoration: InputDecoration(
                                    labelText: AppLocalizations.of(
                                      context,
                                    )!.resolvedByLabel,
                                  ),
                                  items: [
                                    DropdownMenuItem(
                                      value: null,
                                      child: Text(
                                        AppLocalizations.of(
                                          context,
                                        )!.notResolvedStatus,
                                      ),
                                    ),
                                    ...usuariosVM.usuarios.map((u) {
                                      return DropdownMenuItem(
                                        value: u.id,
                                        child: Text(
                                          '${u.nombre} (${_formatRole(u.perfilId)})',
                                        ),
                                      );
                                    }),
                                  ],
                                  onChanged: (val) {
                                    setState(() {
                                      _selectedResolverId = val;
                                    });
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        widget.onCancel?.call();
                        Navigator.of(context).maybePop();
                      },
                      child: Text(AppLocalizations.of(context)!.cancelButton),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _onGuardar,
                      child: Text(AppLocalizations.of(context)!.saveButton),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.problema != null
                          ? AppLocalizations.of(context)!.editProblemTitle
                          : AppLocalizations.of(context)!.reportNewProblemTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildContent(context)),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _detailsController.dispose();
    super.dispose();
  }
}
