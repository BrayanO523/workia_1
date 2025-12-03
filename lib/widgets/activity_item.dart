import 'package:flutter/material.dart';
import 'package:anubis_gpt_logo/models/actividad.dart';
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';

class ActivityItem extends StatelessWidget {
  const ActivityItem({
    super.key,
    required this.actividad,
    this.showClient = true,
    this.clienteNombre,
    this.onTap,
  });

  final Actividad actividad;
  final bool showClient;
  final String? clienteNombre;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final fecha = actividad.fechaActividad;
    final material = actividad.materialesUsados;
    final notas = actividad.notas;
    final horas = actividad.horasTrabajadas;
    final tecnicoNombre = actividad.tecnicoNombre.isNotEmpty
        ? actividad.tecnicoNombre
        : t.unknownTechnicianLabel;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${fecha.day}/${fecha.month}/${fecha.year}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.green.shade100),
                  ),
                  child: Text(
                    '${horas.toStringAsFixed(1)} h',
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Technician Name
            Row(
              children: [
                Icon(
                  Icons.engineering,
                  size: 14,
                  color: Colors.indigo.shade400,
                ),
                const SizedBox(width: 4),
                Text(
                  tecnicoNombre,
                  style: TextStyle(
                    color: Colors.indigo.shade700,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            if (showClient && clienteNombre != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.business,
                    size: 14,
                    color: Colors.blueGrey.shade400,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    clienteNombre!,
                    style: TextStyle(
                      color: Colors.blueGrey.shade700,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            const Divider(height: 16),
            Text(
              actividad.descripcion.trim().isEmpty
                  ? t.noDescriptionLabel
                  : actividad.descripcion,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                height: 1.3,
              ),
            ),
            if (notas.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.yellow.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.yellow.shade100),
                ),
                child: Text(
                  '${t.notesPrefix}$notas',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: Colors.brown.shade700,
                  ),
                ),
              ),
            ],
            if (material != null && material.nombre.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.blue.shade100),
                ),
                child: Text(
                  '${t.materialPrefix}${material.nombre} (${material.cantidad} x ${material.precioUnitario})',
                  style: TextStyle(fontSize: 12, color: Colors.blue.shade800),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
