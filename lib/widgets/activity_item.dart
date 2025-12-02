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

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: ListTile(
        onTap: onTap,
        title: Text(
          actividad.descripcion.trim().isEmpty
              ? t.noDescriptionLabel
              : actividad.descripcion,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            if (showClient && clienteNombre != null)
              Row(
                children: [
                  const Icon(Icons.person, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${t.clientPrefix}$clienteNombre',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            Row(
              children: [
                const Icon(Icons.engineering, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${t.technicianPrefix}$tecnicoNombre',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${t.datePrefix}${fecha.day}/${fecha.month}/${fecha.year}',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              '${t.hoursWorkedPrefix}${horas.toStringAsFixed(1)}',
              style: const TextStyle(fontSize: 12),
            ),
            if (notas.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '${t.notesPrefix}$notas',
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            if (material != null && material.nombre.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '${t.materialPrefix}${material.nombre} (${material.cantidad} x ${material.precioUnitario})',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
