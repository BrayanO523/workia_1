import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:workia/l10n/app_localizations.dart';

/// Sheet that displays a simple chat interface backed by your n8n
/// chatbot workflow. When opened it greets the user and allows them
/// to ask questions. Responses are fetched from the backend and shown
/// in conversation bubbles.
///
/// Se conecta al webhook de n8n usando [_genkitEndpoint]. El endpoint
/// espera un JSON con al menos `message`, `userId`, `empresaId` y
/// `role`, y devuelve un objeto JSON con una clave `reply`.
class ChatbotSheet extends StatefulWidget {
  const ChatbotSheet({
    super.key,
    required this.userId,
    required this.empresaId,
    required this.role,
  });

  /// ID interno del usuario (por ejemplo USR_TECNICO)
  final String userId;

  /// ID de la empresa (por ejemplo EMP_SERVICIOS_DEMO)
  final String empresaId;

  /// Rol/perfil del usuario (PERF_ADMIN, PERF_TEC, etc.)
  final String role;

  @override
  State<ChatbotSheet> createState() => _ChatbotSheetState();
}

class _ChatbotSheetState extends State<ChatbotSheet> {
  final TextEditingController _controller = TextEditingController();
  final List<_ChatMessage> _messages = [];

  /// Endpoint de tu flujo de n8n para el chatbot.
  static const String _genkitEndpoint =
      'https://chatbot523.app.n8n.cloud/webhook/chat';

  /// Credenciales de Basic Auth del webhook (usuario y contraseña).
  static const String _webhookUser = 'anubis';
  static const String _webhookPassword = '123456';

  @override
  void initState() {
    super.initState();
    // Welcome message will be added after build when context is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _messages.insert(
            0,
            _ChatMessage(
              fromUser: false,
              text: AppLocalizations.of(context)!.chatbotWelcomeMessage,
            ),
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final input = _controller.text.trim();
    if (input.isEmpty) return;

    setState(() {
      _messages.add(_ChatMessage(fromUser: true, text: input));
      _controller.clear();
    });

    final reply = await _fetchReply(input);
    setState(() {
      _messages.add(_ChatMessage(fromUser: false, text: reply));
    });
  }

  /// Performs an HTTP call to your n8n backend. Sends the
  /// user message and awaits the bot reply. If the call fails, a
  /// fallback message is returned. Adapt the payload structure and
  /// response parsing to match your backend implementation.
  Future<String> _fetchReply(String message) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      // Construir cabecera de Basic Auth: "Basic base64(user:pass)"
      final basicAuth =
          'Basic ' +
          base64Encode(utf8.encode('$_webhookUser:$_webhookPassword'));

      final payload = {
        'message': message,
        'userId': widget.userId,
        'empresaId': widget.empresaId,
        'role': widget.role,
      };

      debugPrint('Chatbot request to $_genkitEndpoint');
      debugPrint('Payload: $payload');

      if (widget.userId.isEmpty ||
          widget.empresaId.isEmpty ||
          widget.role.isEmpty) {
        debugPrint('Chatbot Error: Missing required fields');
        return 'Error: Missing user information (userId/empresaId/role)';
      }

      final response = await http.post(
        Uri.parse(_genkitEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': basicAuth,
        },
        body: jsonEncode(payload),
      );

      debugPrint('Chatbot response status: ${response.statusCode}');
      debugPrint('Chatbot response body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data.containsKey('reply') && data['reply'] is String) {
          return data['reply'] as String;
        }
      }
      return '${l10n.chatbotErrorNoResponse} (Status: ${response.statusCode})';
    } catch (e) {
      debugPrint('Chatbot exception: $e');
      return l10n.chatbotErrorException;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;
    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          children: [
            // Pull bar
            Container(
              width: 40,
              height: 5,
              margin: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            Text(
              AppLocalizations.of(context)!.chatbotAssistantTitle,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  return _ChatBubble(message: _messages[index]);
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: AppLocalizations.of(
                          context,
                        )!.chatbotInputPlaceholder,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: _sendMessage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  final bool fromUser;
  final String text;
  const _ChatMessage({required this.fromUser, required this.text});
}

class _ChatBubble extends StatelessWidget {
  final _ChatMessage message;
  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.fromUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isUser ? Theme.of(context).primaryColor : Colors.grey[300],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          message.text,
          style: TextStyle(color: isUser ? Colors.white : Colors.black87),
        ),
      ),
    );
  }
}
