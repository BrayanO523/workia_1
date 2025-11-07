import 'package:flutter/material.dart';

import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:anubis_gpt_logo/models/mensaje.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/mensajes_ia_viewmodel.dart';

/// Page for reviewing AI‑generated messages before sending.  In
/// this example the messages are static and the approve action
/// merely shows a snackbar.  Real logic would persist approval
/// state and perhaps send notifications.
class MessagesPage extends StatefulWidget {
  const MessagesPage({
    super.key,
    required this.userName,
    required this.role,
  });

  final String userName;
  final String role;

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  /// Compute the initials of the current user's name.
  String _initials() {
    final parts = widget.userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  void initState() {
    super.initState();
    // Cargar los mensajes utilizando el view model después del primer frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MensajesIAViewModel>().cargarMensajes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mensajes IA'),
        actions: [
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => UserSettingsPage(
                    userName: widget.userName,
                    role: widget.role,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.blue,
                child: Text(
                  _initials(),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Consumer<MensajesIAViewModel>(
        builder: (context, viewModel, child) {
          if (viewModel.cargando) {
            return const Center(child: CircularProgressIndicator());
          }
          final mensajes = viewModel.mensajes;
          if (mensajes.isEmpty) {
            return const Center(child: Text('No hay mensajes pendientes.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: mensajes.length,
            itemBuilder: (context, index) {
              final mensaje = mensajes[index];
              return _MessageItem(
                mensaje: mensaje,
                onApprove: () {
                  viewModel.aprobar(mensaje.id, widget.userName);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Mensaje aprobado.')),
                  );
                },
                onReject: () {
                  viewModel.rechazar(mensaje.id, widget.userName);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Mensaje rechazado.')),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}


class _MessageItem extends StatelessWidget {
  const _MessageItem({
    required this.mensaje,
    required this.onApprove,
    required this.onReject,
  });

  final MensajeIA mensaje;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mostrar el texto sugerido del mensaje
            Text(
              mensaje.textoSugerido,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 8),
            // Mostrar la fecha de envío y el canal
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${mensaje.fechaEnvio.day}/${mensaje.fechaEnvio.month}/${mensaje.fechaEnvio.year}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Text(
                  mensaje.canal,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Mostrar un chip con el estado
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                label: Text(
                  mensaje.estado,
                  style: const TextStyle(color: Colors.white),
                ),
                backgroundColor: mensaje.estado == 'pendiente'
                    ? Colors.orange
                    : mensaje.estado == 'aprobado'
                        ? Colors.green
                        : Colors.red,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: onApprove,
                  child: const Text('Aprobar'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onReject,
                  child: const Text('Rechazar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}