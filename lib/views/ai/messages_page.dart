import 'package:flutter/material.dart';

import 'package:anubis_gpt_logo/views/settings/user_settings_page.dart';
import 'package:provider/provider.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/mensajes_ia_viewmodel.dart';
import 'package:anubis_gpt_logo/presentation/viewmodels/trabajos_viewmodel.dart';
import 'package:anubis_gpt_logo/models/job.dart';
import 'package:anubis_gpt_logo/models/mensaje.dart';
import 'package:anubis_gpt_logo/l10n/app_localizations.dart';

/// Page for reviewing AI‑generated messages before sending.  In
/// this example the messages are static and the approve action
/// merely shows a snackbar.  Real logic would persist approval
/// state and perhaps send notifications.
class MessagesPage extends StatefulWidget {
  const MessagesPage({
    super.key,
    required this.userName,
    required this.role,
    required this.userId,
    required this.empresaId,
  });

  final String userName;
  final String role;
  final String userId;
  final String empresaId;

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
                onApprove: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await viewModel.aprobar(mensaje.id, widget.userName);
                    if (!mounted) return;
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Mensaje aprobado.')),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('No se pudo aprobar el mensaje: $e'),
                      ),
                    );
                  }
                },
                onReject: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await viewModel.rechazar(mensaje.id, widget.userName);
                    if (!mounted) return;
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Mensaje rechazado.')),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('No se pudo rechazar el mensaje: $e'),
                      ),
                    );
                  }
                },
              );
            },
          );
        },
      ),
      // Botón flotante para generar nuevos mensajes mediante IA.
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateReminderDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Generar recordatorio'),
      ),
    );
  }

  /// Muestra un diálogo que permite seleccionar un trabajo y generar un
  /// recordatorio mediante IA.  Este diálogo obtiene la lista de trabajos
  /// del [TrabajosViewModel] y, al confirmar, construye un objeto
  /// [MensajeIA] con los datos seleccionados y lo agrega a través del
  /// [MensajesIAViewModel].
  void _showCreateReminderDialog(BuildContext context) {
    final trabajosVM = context.read<TrabajosViewModel>();
    final mensajesVM = context.read<MensajesIAViewModel>();
    final trabajos = trabajosVM.trabajos;

    showDialog(
      context: context,
      builder: (context) {
        Trabajo? selectedTrabajo = trabajos.isNotEmpty ? trabajos.first : null;
        String canal = 'email';
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Generar recordatorio IA'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Selector de trabajo
                  DropdownButton<Trabajo>(
                    isExpanded: true,
                    value: selectedTrabajo,
                    items: trabajos.map((trabajo) {
                      return DropdownMenuItem(
                        value: trabajo,
                        child: Text(trabajo.titulo),
                      );
                    }).toList(),
                    onChanged: (nuevo) {
                      setState(() {
                        selectedTrabajo = nuevo;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  // Campo de canal (por defecto 'email')
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Canal (por ejemplo, email)',
                    ),
                    controller: TextEditingController(text: canal),
                    onChanged: (value) {
                      setState(() {
                        canal = value;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(AppLocalizations.of(context)!.cancelButton),
                ),
                TextButton(
                  onPressed: () async {
                    if (selectedTrabajo != null) {
                      final nuevo = MensajeIA(
                        id: '',
                        empresaId: 'empresa_predeterminada',
                        clienteId: selectedTrabajo!.cliente,
                        trabajoId: selectedTrabajo!.id,
                        fechaEnvio: DateTime.now(),
                        textoSugerido: 'Generando mensaje...',
                        canal: canal,
                        estado: 'pendiente',
                      );
                      final navigator = Navigator.of(context);
                      final messenger = ScaffoldMessenger.of(this.context);
                      try {
                        await mensajesVM.agregar(nuevo);
                        if (!context.mounted || !mounted) return;
                        navigator.pop();
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Recordatorio generado y en cola'),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted || !mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'No se pudo generar el recordatorio: $e',
                            ),
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Generar'),
                ),
              ],
            );
          },
        );
      },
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
  final Future<void> Function() onApprove;
  final Future<void> Function() onReject;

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
            Text(mensaje.textoSugerido, style: const TextStyle(fontSize: 14)),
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
            if (mensaje.destinatarios.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: mensaje.destinatarios.map((dest) {
                  final estado = dest.estado.toLowerCase();
                  final Color baseColor;
                  if (estado == 'enviado') {
                    baseColor = Colors.green;
                  } else if (estado == 'error') {
                    baseColor = Colors.red;
                  } else {
                    baseColor = Colors.blueGrey;
                  }
                  final rol = dest.rol.isNotEmpty
                      ? dest.rol[0].toUpperCase() + dest.rol.substring(1)
                      : 'Destinatario';
                  final label = dest.email.isNotEmpty
                      ? '$rol (${dest.email})'
                      : rol;
                  return Chip(
                    backgroundColor: baseColor.withValues(alpha: 0.12),
                    label: Text(
                      '$label • ${dest.estado}',
                      style: TextStyle(color: baseColor),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () async => onApprove(),
                  child: const Text('Aprobar'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () async => onReject(),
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
