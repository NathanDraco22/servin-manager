import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:service_manager_front/src/domain/models/telegram_bots.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';

Future<void> showTelegramBotViewerDialog(
  BuildContext context, {
  required TelegramBotInDb bot,
}) async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => TelegramBotViewerScreen(bot: bot),
    ),
  );
}

class TelegramBotViewerScreen extends StatefulWidget {
  const TelegramBotViewerScreen({super.key, required this.bot});

  final TelegramBotInDb bot;

  @override
  State<TelegramBotViewerScreen> createState() => _TelegramBotViewerScreenState();
}

class _TelegramBotViewerScreenState extends State<TelegramBotViewerScreen> {
  bool _showToken = false;
  bool _isInspecting = false;
  TelegramBotInspectResult? _inspectResult;
  String? _inspectError;
  String? _currentChatId;

  @override
  void initState() {
    super.initState();
    _currentChatId = widget.bot.chatId;
  }

  Future<void> _inspectBot() async {
    setState(() {
      _isInspecting = true;
      _inspectError = null;
    });
    try {
      final repo = context.read<TelegramBotsRepository>();
      final result = await repo.inspectById(widget.bot.id);
      if (!mounted) return;
      setState(() {
        _inspectResult = result;
        _isInspecting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _inspectError = e.toString();
        _isInspecting = false;
      });
    }
  }

  Future<void> _assignChatId(String chatId) async {
    try {
      final repo = context.read<TelegramBotsRepository>();
      await repo.updateTelegramBotById(
        widget.bot.id,
        UpdateTelegramBot(chatId: chatId),
      );
      if (!mounted) return;
      setState(() => _currentChatId = chatId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chat ID actualizado a $chatId')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al actualizar Chat ID: $e')),
      );
    }
  }

  String _maskToken(String token) {
    if (token.length <= 10) return '••••••••••';
    return '${token.substring(0, 6)}••••••${token.substring(token.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    final bot = widget.bot;
    return Scaffold(
      appBar: AppBar(
        title: Text(bot.name),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              _InfoTile(label: 'Nombre', value: bot.name),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Token', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  _showToken ? bot.token : _maskToken(bot.token),
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(_showToken ? Icons.visibility_off : Icons.visibility),
                      tooltip: _showToken ? 'Ocultar' : 'Mostrar',
                      onPressed: () => setState(() => _showToken = !_showToken),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy),
                      tooltip: 'Copiar Token',
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: bot.token));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Token copiado al portapapeles')),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(),
              _InfoTile(
                label: 'Chat ID',
                value: (_currentChatId != null && _currentChatId!.isNotEmpty)
                    ? _currentChatId!
                    : 'No configurado',
              ),
              const Divider(),
              _InfoTile(
                label: 'Descripción',
                value: (bot.description != null && bot.description!.isNotEmpty)
                    ? bot.description!
                    : 'Sin descripción',
              ),
              const Divider(),
              _InfoTile(
                label: 'Estado',
                value: bot.isActive ? 'Activo' : 'Inactivo',
              ),
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: _isInspecting ? null : _inspectBot,
                icon: _isInspecting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.radar_rounded),
                label: const Text('Verificar Bot y Detectar Chats'),
              ),
              if (_inspectError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _inspectError!,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
              if (_inspectResult != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _inspectResult!.botUsername != null
                              ? 'Bot verificado: @${_inspectResult!.botUsername}'
                              : 'Bot verificado',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (_inspectResult!.warning != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _inspectResult!.warning!,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        if (_inspectResult!.chats.isEmpty)
                          const Text(
                            'No se encontraron chats recientes. Envía /start o menciona al bot en un grupo y vuelve a consultar.',
                            style: TextStyle(fontSize: 13),
                          )
                        else
                          ..._inspectResult!.chats.map(
                            (chat) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(chat.title),
                              subtitle: Text('ID: ${chat.chatId} · ${chat.type}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.copy, size: 18),
                                    tooltip: 'Copiar Chat ID',
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: chat.chatId),
                                      );
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Chat ID copiado'),
                                        ),
                                      );
                                    },
                                  ),
                                  TextButton(
                                    onPressed: () => _assignChatId(chat.chatId),
                                    child: const Text('Usar'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(value),
    );
  }
}
