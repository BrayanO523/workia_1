import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:anubis_gpt_logo/models/actividad.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';

/// Página que muestra las actividades registradas para un trabajo
/// determinado y permite agregar nuevas actividades.  Cada
/// actividad almacena la descripción, horas trabajadas, fecha y
/// notas.  Al agregar una actividad se guarda de manera local
/// mediante el [TrabajosViewModel].
class JobActivitiesPage extends StatefulWidget {
  const JobActivitiesPage({
    super.key,
    required this.job,
    required this.role,
    required this.userName,
  });

  final Trabajo job;
  final String role;
  final String userName;

  @override
  State<JobActivitiesPage> createState() => _JobActivitiesPageState();
}

class _JobActivitiesPageState extends State<JobActivitiesPage> {
  @override
  Widget build(BuildContext context) {
    final trabajosVM = context.watch<TrabajosViewModel>();
    // Obtener la lista de actividades para el trabajo a partir de
    // su identificador.  Si no existen actividades se devuelve una
    // lista vacía.
    final actividades = trabajosVM.obtenerActividades(widget.job.id);
    return Scaffold(
      appBar: AppBar(title: Text('Actividades - ${widget.job.titulo}')),
      body: actividades.isEmpty
          ? const Center(child: Text('No hay actividades registradas.'))
          : ListView.builder(
              itemCount: actividades.length,
              itemBuilder: (context, index) {
                final act = actividades[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(act.descripcion),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            'Fecha: ${act.fechaActividad.day}/${act.fechaActividad.month}/${act.fechaActividad.year}'),
                        Text('Horas trabajadas: '
                            '${act.horasTrabajadas.toStringAsFixed(2)}'),
                        Text('Técnico: ${act.empleadoId}'),
                        if (act.notas.isNotEmpty)
                          Text('Notas: ${act.notas}'),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddActivityDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Muestra un cuadro de diálogo para agregar una nueva actividad.
  /// Los campos incluyen descripción, horas trabajadas y notas
  /// opcionales.  Al confirmar se crea un objeto [Actividad] y se
  /// agrega a través del [TrabajosViewModel].
  void _showAddActivityDialog(BuildContext context) {
    final descController = TextEditingController();
    final horasController = TextEditingController();
    final notasController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nueva actividad'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: horasController,
                  decoration: const InputDecoration(
                    labelText: 'Horas trabajadas',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notasController,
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
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                final desc = descController.text.trim();
                final horasStr = horasController.text.trim();
                if (desc.isNotEmpty && horasStr.isNotEmpty) {
                  final horas = double.tryParse(horasStr) ?? 0.0;
                  final actividad = Actividad(
                    trabajoId: widget.job.id,
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    empleadoId: widget.userName,
                    fechaActividad: DateTime.now(),
                    descripcion: desc,
                    horasTrabajadas: horas,
                    materialesUsados: null,
                    notas: notasController.text.trim(),
                  );
                  context.read<TrabajosViewModel>().agregarActividad(
                        widget.job.id,
                        actividad,
                      );
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
  }
}