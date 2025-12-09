import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
    this.showDropdownIcon = false,
  });

  final String status;
  final bool showDropdownIcon;

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    String label;

    final normalized = status.replaceAll('_', ' ').toLowerCase();

    switch (normalized) {
      case 'pendiente':
        backgroundColor = Theme.of(context).primaryColor.withValues(alpha: 0.2);
        textColor = Theme.of(context).primaryColor;
        label = 'Pendiente';
        break;
      case 'en progreso':
        backgroundColor = Colors.orange.shade100;
        textColor = Colors.orange.shade800;
        label = 'En Progreso';
        break;
      case 'finalizado':
      case 'completo':
        backgroundColor = Colors.green.shade100;
        textColor = Colors.green.shade800;
        label = 'Finalizado';
        break;
      case 'cancelado':
        backgroundColor = Colors.red.shade100;
        textColor = Colors.red.shade800;
        label = 'Cancelado';
        break;
      default:
        backgroundColor = Colors.grey.shade200;
        textColor = Colors.grey.shade800;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          if (showDropdownIcon) ...[
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, size: 16, color: textColor),
          ],
        ],
      ),
    );
  }
}
