import 'package:flutter/material.dart';

import '../models/problem.dart';
import '../models/job.dart';
import '../models/gasto.dart';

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
  });

  /// Nombre del usuario que reporta el problema.
  final String userName;

  /// Rol del usuario que reporta el problema.
  final String role;

  /// Lista de trabajos disponibles para asociar.
  final List<Job> jobs;

  /// Lista de gastos disponibles para asociar.
  final List<Gasto> gastos;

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
  }

  String _getDefaultTipo() {
    // Si se pasan tipos permitidos, usar el primero.
    if (widget.allowedTipos != null && widget.allowedTipos!.isNotEmpty) {
      return widget.allowedTipos!.first;
    }
    // Determinar tipo por rol.
    if (widget.role == 'PERF_TEC') {
      return 'Trabajo';
    } else if (widget.role == 'PERF_FIN') {
      return 'Gasto';
    }
    return 'Otro';
  }

  List<DropdownMenuItem<String>> _buildRefItems() {
    if (_selectedTipo == 'Trabajo') {
      return widget.jobs
          .map((t) => DropdownMenuItem(
                value: t.id,
                child: Text(t.titulo),
              ))
          .toList();
    } else if (_selectedTipo == 'Gasto') {
      return widget.gastos
          .map((g) => DropdownMenuItem(
                value: g.id,
                child: Text('Gasto \$${g.monto.toStringAsFixed(2)}'),
              ))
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
    final problema = Problema(
      titulo: title,
      detalles: details,
      nombreReportante: widget.userName,
      rolReportante: widget.role,
      direccion: address.isEmpty ? null : address,
      rutaImagen: image.isEmpty ? null : image,
      referenciaTipo: _selectedTipo,
      referenciaId: _selectedTipo == 'Otro' ? null : _selectedRefId,
    );
    widget.onSave(problema);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nuevo problema',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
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
                initialValue: _selectedTipo,
                decoration: const InputDecoration(
                  labelText: 'Tipo de referencia',
                  border: OutlineInputBorder(),
                ),
                items: (widget.allowedTipos ?? ['Trabajo', 'Gasto', 'Otro'])
                    .map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text(t),
                      ),
                    )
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
                initialValue: _selectedRefId,
                decoration: InputDecoration(
                  labelText: _selectedTipo == 'Trabajo'
                      ? 'Seleccionar trabajo'
                      : 'Seleccionar gasto',
                  border: const OutlineInputBorder(),
                ),
                items: _buildRefItems(),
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

  @override
  void dispose() {
    _titleController.dispose();
    _detailsController.dispose();
    _addressController.dispose();
    _imageController.dispose();
    super.dispose();
  }
}