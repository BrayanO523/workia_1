import 'package:flutter/material.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:anubis_gpt_logo/views/jobs/job_form_page.dart';
import 'package:anubis_gpt_logo/views/jobs/job_activities_page.dart';
import 'package:anubis_gpt_logo/widgets/mini_map.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';

/// Displays detailed information about a single job.  Allows the
/// user to edit or delete the job via the provided
/// [JobsController].  Deletion requires confirmation.
/// Página que muestra información detallada de un trabajo y permite
/// editarlo o cancelarlo.
class JobDetailPage extends StatelessWidget {
  const JobDetailPage({
    super.key,
    required this.job,
    required this.role,
    required this.userName,
  });
  final Job job;
  final String role;
  final String userName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(job.titulo)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Título: ${job.titulo}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            // Mostrar el cliente principal y la lista completa de clientes
            if (job.clientesAsignados.isNotEmpty) ...[
              Text('Clientes asignados: ${job.clientesAsignados.join(', ')}'),
            ] else
              Text('Cliente: ${job.cliente}'),
            const SizedBox(height: 8),
            Text('Inicio: ${job.fechaInicio.day}/${job.fechaInicio.month}/${job.fechaInicio.year}'),
            const SizedBox(height: 8),
            Text('Fin: ${job.fechaFin.day}/${job.fechaFin.month}/${job.fechaFin.year}'),
            const SizedBox(height: 8),
            Text('Estado: ${job.estado}'),
            const SizedBox(height: 8),
            // Mostrar técnicos asignados, si los hay
            if (job.empleadosAsignados.isNotEmpty)
              Text('Técnicos asignados: ${job.empleadosAsignados.join(', ')}'),
            const SizedBox(height: 8),
            if (role != 'PERF_TEC')
              Text('Costo: \$${job.costo.toStringAsFixed(2)}'),
            if (job.ubicacion != null && job.ubicacion!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Ubicación: ${job.ubicacion}'),
            ],
            if (job.latitud != null && job.longitud != null) ...[
              const SizedBox(height: 16),
              MiniMap(
                lat: job.latitud!,
                lng: job.longitud!,
                width: 900,
                height: 320,
              ),
            ],
            const SizedBox(height: 24),
            // Botón para ver actividades del trabajo.  Disponible para
            // todos los roles.  Abre una nueva página que muestra las
            // actividades asociadas y permite registrar nuevas.
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => JobActivitiesPage(
                        job: job,
                        role: role,
                        userName: userName,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.list_alt),
                label: const Text('Ver actividades'),
              ),
            ),
            const SizedBox(height: 16),
            // Acciones solo disponibles para administradores y finanzas.
            if (role != 'PERF_TEC')
              Row(
                children: [
                  ElevatedButton(
                    onPressed: () async {
                    // Capturar ViewModel y Navigator antes de operaciones asincrónicas
                      final trabajosVM = context.read<TrabajosViewModel>();
                      final navigator = Navigator.of(context);
                      await navigator.push(
                        MaterialPageRoute(
                          builder: (_) => JobFormPage(
                            job: job,
                            role: role,
                          ),
                        ),
                      );
                      // Recargar trabajos al volver usando el ViewModel capturado
                      await trabajosVM.cargarTrabajos();
                      // Utilizar navigator capturado para cerrar sin usar contexto tras el await
                      navigator.pop();
                    },
                    child: const Text('Editar'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () async {
                      // Capturar ViewModel y Navigator antes de operaciones asíncronas
                      final trabajosVM = context.read<TrabajosViewModel>();
                      final navigator = Navigator.of(context);
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) {
                          return AlertDialog(
                            title: const Text('Eliminar trabajo'),
                            content: const Text(
                                '¿Está seguro de que desea eliminar este trabajo?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext, false),
                                child: const Text('Cancelar'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(dialogContext, true),
                                child: const Text('Eliminar'),
                              ),
                            ],
                          );
                        },
                      );
                      if (confirm ?? false) {
                        // Cancelar el trabajo a través del view model
                        await trabajosVM.cancelar(job.id);
                        // Cerrar la página utilizando el navigator capturado
                        navigator.pop();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    child: const Text('Eliminar'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}