import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:anubis_gpt_logo/models/job.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/views/jobs/job_form_page.dart';
import 'package:anubis_gpt_logo/widgets/mini_map.dart';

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

  @override
  Widget build(BuildContext context) {
    final job = widget.job;

    return Scaffold(
      appBar: AppBar(
        title: Text(job.titulo),
        actions: [
          if (widget.role != 'PERF_TEC')
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Editar trabajo',
              onPressed: () async {
                final trabajosVM = context.read<TrabajosViewModel>();
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => JobFormPage(job: job, role: widget.role),
                  ),
                );
                await trabajosVM.cargarTrabajos();
                setState(() {});
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMapSection(),
            const SizedBox(height: 16),
            Text(
              'Actividades',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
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
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MAPA DEL TRABAJO (usa latitud / longitud del modelo Trabajo)
  // ---------------------------------------------------------------------------

  Widget _buildMapSection() {
    final lat = widget.job.latitud;
    final lng = widget.job.longitud;

    Widget child;

    if (lat == null || lng == null || (lat == 0 && lng == 0)) {
      child = const Center(
        child: Text(
          'No hay información de ubicación para este trabajo.',
          textAlign: TextAlign.center,
        ),
      );
    } else {
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: MiniMap(lat: lat, lng: lng),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Lat: $lat, Lng: $lng',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                final uri = Uri.parse(
                  'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
                );
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.map_outlined),
              label: const Text('Abrir en Google Maps'),
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(12),
      child: child,
    );
  }

  // ---------------------------------------------------------------------------
  // LISTA DE ACTIVIDADES
  // ---------------------------------------------------------------------------

  Widget _buildActivitiesList() {
    final jobId = widget.job.id;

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
        final filteredDocs = docs.where((doc) {
          final data = doc.data();
          final desc = (data['descripcion'] ?? '').toString().toLowerCase();
          final notes = (data['notas'] ?? '').toString().toLowerCase();
          final empleado = (data['empleadoId'] ?? '').toString().toLowerCase();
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

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredDocs.length,
          separatorBuilder: (_, __) => const Divider(height: 12),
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

            return ListTile(
              title: Text(
                descripcion.toString().trim().isEmpty
                    ? '(Sin descripción)'
                    : descripcion,
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (fecha != null)
                    Text(
                      'Fecha: ${fecha.day}/${fecha.month}/${fecha.year}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  Text(
                    'Horas trabajadas: ${horas.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (notas.toString().trim().isNotEmpty)
                    Text('Notas: $notas', style: const TextStyle(fontSize: 12)),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // FORMULARIO PARA AGREGAR ACTIVIDAD
  // ---------------------------------------------------------------------------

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
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: horasCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Horas trabajadas',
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
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              child: const Text('Guardar'),
              onPressed: () async {
                final desc = descripcionCtrl.text.trim();
                final notas = notasCtrl.text.trim();
                final horasText = horasCtrl.text.trim();

                double horas = 0;
                if (horasText.isNotEmpty) {
                  horas = double.tryParse(horasText) ?? 0;
                }

                await FirebaseFirestore.instance.collection('actividades').add({
                  'trabajoId': widget.job.id,
                  'descripcion': desc,
                  'notas': notas,
                  'horasTrabajadas': horas,
                  'empleadoId': widget.userName,
                  'fechaActividad': FieldValue.serverTimestamp(),
                });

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
}
