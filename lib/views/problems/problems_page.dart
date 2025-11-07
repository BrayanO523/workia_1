import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/problem.dart';
import '../../presentation/viewmodels/problemas_viewmodel.dart';
import '../../presentation/viewmodels/trabajos_viewmodel.dart';
import '../../presentation/viewmodels/gastos_viewmodel.dart';
import '../../widgets/dialogo_reporte_problema.dart';
import '../../models/job.dart';
import '../../models/gasto.dart';

/// Página para visualizar y reportar problemas.
///
/// - Los administradores ven todos los problemas y sólo pueden
///   visualizar la información (no pueden resolver ni ignorar desde
///   aquí).
/// - Los técnicos y el personal de finanzas ven únicamente los
///   problemas reportados por ellos mismos y pueden registrar
///   nuevos problemas mediante el botón flotante.
class ProblemsPage extends StatelessWidget {
  const ProblemsPage({
    super.key,
    required this.userName,
    required this.role,
  });

  final String userName;
  final String role;

  @override
  Widget build(BuildContext context) {
    final problemasVM = context.watch<ProblemasViewModel>();
    final trabajosVM = context.read<TrabajosViewModel>();
    final gastosVM = context.read<GastosViewModel>();
    // Determinar la lista de problemas según el rol.
    final List<Problem> problems = role == 'PERF_ADMIN'
        ? problemasVM.problemas
        : problemasVM.problemas
            .where((p) => p.reporterName == userName)
            .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Problemas'),
      ),
      body: problems.isEmpty
          ? const Center(child: Text('No hay problemas reportados.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: problems.length,
              itemBuilder: (context, index) {
                final problema = problems[index];
                return _ProblemCard(
                  problem: problema,
                  role: role,
                  trabajos: trabajosVM.trabajos,
                  gastos: gastosVM.gastos,
                );
              },
            ),
      floatingActionButton: role == 'PERF_ADMIN'
          ? null
          : FloatingActionButton(
              onPressed: () {
                // Mostrar el diálogo reutilizable para reportar problema.
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => DialogoReporteProblema(
                    userName: userName,
                    role: role,
                    jobs: trabajosVM.trabajos,
                    gastos: gastosVM.gastos,
                    onSave: (problema) {
                      // Agregar el problema al ViewModel correspondiente.
                      problemasVM.agregar(problema);
                    },
                  ),
                );
              },
              child: const Icon(Icons.add),
            ),
    );
  }

  // Método legacy _showAddProblemSheet eliminado.  Se usa
  // DialogoReporteProblema en su lugar.
}

/// Tarjeta para mostrar un problema individual en la lista.  Se
/// encarga de construir el texto de referencia en función del
/// tipo e identificador relacionados.  La tarjeta muestra
/// título, detalles, referencia (si aplica), dirección e
/// imagen, así como el reportante si el rol actual es
/// administrador.
class _ProblemCard extends StatelessWidget {
  const _ProblemCard({
    required this.problem,
    required this.role,
    required this.trabajos,
    required this.gastos,
  });

  final Problem problem;
  final String role;
  final List<Job> trabajos;
  final List<Gasto> gastos;

  @override
  Widget build(BuildContext context) {
    // Construir texto de referencia según el tipo.
    String refText = 'Tipo: ${problem.referenciaTipo}';
    if (problem.referenciaTipo == 'Trabajo' && problem.referenciaId != null) {
      final matching = trabajos.where((t) => t.id == problem.referenciaId).toList();
      if (matching.isNotEmpty) {
        final job = matching.first;
        refText = 'Trabajo: ${job.titulo}';
      } else {
        refText = 'Trabajo id ${problem.referenciaId}';
      }
    } else if (problem.referenciaTipo == 'Gasto' && problem.referenciaId != null) {
      final matching = gastos.where((g) => g.id == problem.referenciaId).toList();
      if (matching.isNotEmpty) {
        final gasto = matching.first;
        refText = 'Gasto: \$${gasto.monto.toStringAsFixed(2)}';
      } else {
        refText = 'Gasto id ${problem.referenciaId}';
      }
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            problem.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(problem.details),
          if (problem.referenciaTipo != 'Otro')
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Referencia: $refText',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          if (problem.address != null && problem.address!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Dirección: ${problem.address!}',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
          if (problem.imagePath != null && problem.imagePath!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Imagen: ${problem.imagePath!}',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
          if (role == 'PERF_ADMIN')
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Reportado por: ${problem.reporterName} (${problem.reporterRole})',
                style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}