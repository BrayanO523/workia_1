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
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_asignados_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';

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

  /// Tipos de referencia permitidos.  Si se omite se
  /// determinará a partir del rol del usuario.
  final List<String>? allowedTipos;

  /// Callback que se ejecuta cuando el usuario confirma.  Se
  /// proporciona la nueva instancia de [Problema].
  final void Function(Problema) onSave;

  /// Callback opcional para cuando el usuario cancela.
  final VoidCallback? onCancel;

  @override
  State<DialogoReporteProblema> createState() => _DialogoReporteProblemaState();
}

class _DialogoReporteProblemaState extends State<DialogoReporteProblema> {
  final _titleController = TextEditingController();
  final _detailsController = TextEditingController();
  final _addressController = TextEditingController();
  final _imageController = TextEditingController();

  late String _selectedTipo;
  String? _selectedRefId;

  @override
  void initState() {
    super.initState();
    // Establecer tipo predeterminado según el rol o allowedTipos.
    _selectedTipo = _getDefaultTipo();

    // Si es Admin, asegurar que las asignaciones estén cargadas
    if (widget.role == 'PERF_ADMIN') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<TrabajosAsignadosViewModel>().cargarTrabajosAsignados();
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

  List<DropdownMenuItem<String>> _buildRefItems(BuildContext context) {
    if (_selectedTipo == 'Trabajo') {
      // Determinar la lista de asignaciones disponibles.
      List<TrabajoAsignado> asignaciones = widget.trabajosAsignados;

      // Si es Admin o la lista está vacía, intentar cargar todas las asignaciones del VM
      if (widget.role == 'PERF_ADMIN' || asignaciones.isEmpty) {
        try {
          // Usamos el VM que se pasa como argumento (obtenido via watch en build)
          final vm = context.watch<TrabajosAsignadosViewModel>();
          asignaciones = vm.trabajos;
        } catch (_) {
          // Mantener la lista actual si falla
        }
      }

      if (asignaciones.isNotEmpty) {
        return asignaciones.map((a) {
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
          return DropdownMenuItem(value: a.id, child: Text(titulo));
        }).toList();
      }

      // Fallback: utilizar trabajos del catálogo
      List<Job> genericJobs = widget.jobs;
      if (genericJobs.isEmpty) {
        try {
          final vm = context.read<TrabajosViewModel>();
          genericJobs = vm.trabajos;
        } catch (_) {
          // Ignorar
        }
      }

      return genericJobs
          .map((t) => DropdownMenuItem(value: t.id, child: Text(t.titulo)))
          .toList();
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
    final address = _addressController.text.trim();
    final image = _imageController.text.trim();
    if (title.isEmpty || details.isEmpty) {
      // Campos obligatorios
      return;
    }
    // Construir la instancia de Problema.  Dependiendo del tipo de
    // referencia y la selección realizada, se asignan también los
    // identificadores de asignación, trabajo y cliente.  Esto permite
    // vincular el problema a una ejecución concreta del servicio o a
    // un gasto específico.
    String trabajoAsignadoId = '';
    String trabajoId = '';
    String clienteId = '';
    if (_selectedTipo == 'Trabajo' && _selectedRefId != null) {
      // Buscar en la lista de asignaciones; si existe, utilizar sus
      // campos.  En caso contrario, buscar en la lista de trabajos
      // genéricos (catalogo) y dejar otros campos vacíos.
      TrabajoAsignado? asig;
      try {
        asig = widget.trabajosAsignados.firstWhere(
          (a) => a.id == _selectedRefId,
        );
      } catch (_) {
        asig = null;
      }
      if (asig != null) {
        trabajoAsignadoId = asig.id;
        trabajoId = asig.trabajoId;
        clienteId = asig.clienteId;
      }
    } else if (_selectedTipo == 'Gasto' && _selectedRefId != null) {
      // Si el problema referencia a un gasto, copiar los IDs de la
      // asignación, del trabajo y del cliente del gasto.  Esto sólo
      // funciona si el gasto contiene esos campos (modificado en el
      // modelo de Gasto).
      Gasto? gasto;
      try {
        gasto = widget.gastos.firstWhere((g) => g.id == _selectedRefId);
      } catch (_) {
        gasto = null;
      }
      if (gasto != null) {
        trabajoAsignadoId = gasto.trabajoAsignadoId;
        trabajoId = gasto.trabajoId;
        clienteId = gasto.clienteId;
      }
    }
    final problema = Problema(
      titulo: title,
      detalles: details,
      nombreReportante: widget.userName,
      rolReportante: widget.role,
      direccion: address.isEmpty ? null : address,
      rutaImagen: image.isEmpty ? null : image,
      referenciaTipo: _selectedTipo,
      referenciaId: _selectedTipo == 'Otro' ? null : _selectedRefId,
      trabajoAsignadoId: trabajoAsignadoId,
      trabajoId: trabajoId,
      clienteId: clienteId,
      creadoPor: widget.userName,
      actualizadoPor: widget.userName,
    );
    widget.onSave(problema);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    // Construir el contenido principal del diálogo en un método para
    // simplificar la estructura.  Este contenido se insertará dentro de
    // un DraggableScrollableSheet para permitir el desplazamiento y
    // evitar que el bottom sheet se cierre al arrastrar hacia abajo.
    Widget _buildContent(BuildContext context) {
      return SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _detailsController,
                decoration: const InputDecoration(
                  labelText: 'Detalles',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 8),
              // Mostrar tipo de referencia.  Si hay más de un tipo
              // permitido, mostrar selector; de lo contrario, un texto
              if ((widget.allowedTipos ?? [_selectedTipo]).length > 1)
                DropdownButtonFormField<String>(
                  value: _selectedTipo,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de referencia',
                    border: OutlineInputBorder(),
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
                Text('Tipo de referencia: $_selectedTipo'),
              const SizedBox(height: 8),
              if (_selectedTipo != 'Otro')
                DropdownButtonFormField<String>(
                  value: _selectedRefId,
                  decoration: InputDecoration(
                    // Cambiar la etiqueta según si se usan asignaciones.
                    labelText: _selectedTipo == 'Trabajo'
                        ? (widget.trabajosAsignados.isNotEmpty
                              ? 'Seleccionar asignación'
                              : 'Seleccionar trabajo')
                        : 'Seleccionar gasto',
                    border: const OutlineInputBorder(),
                  ),
                  items: _buildRefItems(context),
                  onChanged: (val) {
                    setState(() {
                      _selectedRefId = val;
                    });
                  },
                ),
              const SizedBox(height: 8),
              TextField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Dirección (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _imageController,
                decoration: const InputDecoration(
                  labelText: 'Ruta de imagen (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      widget.onCancel?.call();
                      Navigator.of(context).maybePop();
                    },
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _onGuardar,
                    child: const Text('Guardar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            // Encabezado con título y botón cerrar.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Nuevo problema',
                      style: TextStyle(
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
            // Contenido desplazable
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
    _addressController.dispose();
    _imageController.dispose();
    super.dispose();
  }
}
