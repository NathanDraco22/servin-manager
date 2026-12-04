import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:service_manager_front/src/domain/models/telegram_bots.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';
import 'package:service_manager_front/src/modules/telegram_bot/cubit/write_telegram_bot_cubit.dart';
import 'package:service_manager_front/widgets/dialogs/dialog_manager.dart';
import 'package:service_manager_front/widgets/dialogs/loading_dialog.dart';

Future<void> showTelegramBotEditorDialog(
  BuildContext context, {
  TelegramBotInDb? bot,
}) async {
  final writeCubit = context.read<WriteTelegramBotCubit>();
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => BlocProvider.value(
        value: writeCubit,
        child: TelegramBotEditorScreen(bot: bot),
      ),
    ),
  );
}

class TelegramBotEditorScreen extends StatefulWidget {
  const TelegramBotEditorScreen({super.key, this.bot});

  final TelegramBotInDb? bot;

  @override
  State<TelegramBotEditorScreen> createState() => _TelegramBotEditorScreenState();
}

class _TelegramBotEditorScreenState extends State<TelegramBotEditorScreen> {
  final formKey = GlobalKey<FormState>();
  late UpdateTelegramBot _updateBot;
  late final TextEditingController _chatIdController;
  bool _obscureToken = true;
  bool _isInspecting = false;

  @override
  void initState() {
    super.initState();
    if (widget.bot == null) {
      _updateBot = UpdateTelegramBot(isActive: true);
    } else {
      _updateBot = UpdateTelegramBot.fromJson(widget.bot!.toJson());
    }
    _chatIdController = TextEditingController(text: _updateBot.chatId ?? '');
  }

  @override
  void dispose() {
    _chatIdController.dispose();
    super.dispose();
  }

  Future<void> _detectChats() async {
    final token = _updateBot.token?.trim() ?? '';
    if (token.isEmpty) {
      DialogManager.showErrorDialog(
        context,
        'Primero ingresa el Token de BotFather para detectar los chats.',
      );
      return;
    }

    setState(() => _isInspecting = true);
    try {
      final repo = context.read<TelegramBotsRepository>();
      final result = await repo.inspectByToken(token);
      if (!mounted) return;
      setState(() => _isInspecting = false);

      final selected = await showDialog<DetectedTelegramChat>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            result.botUsername != null
                ? 'Chats de @${result.botUsername}'
                : 'Chats detectados',
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (result.warning != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Text(
                      result.warning!,
                      style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (result.chats.isEmpty)
                  const Text(
                    'No se encontraron chats recientes.\n\n'
                    'Envía /start al bot por privado o menciona al bot en el grupo '
                    '(@bot hola) y vuelve a intentarlo.',
                    style: TextStyle(fontSize: 13),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: result.chats.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        final chat = result.chats[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            chat.type == 'private'
                                ? Icons.person_outline
                                : Icons.groups_outlined,
                          ),
                          title: Text(chat.title),
                          subtitle: Text(
                            'ID: ${chat.chatId} · ${chat.type}'
                            '${chat.username != null ? ' · @${chat.username}' : ''}',
                          ),
                          onTap: () => Navigator.pop(ctx, chat),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );

      if (selected != null && mounted) {
        setState(() {
          _chatIdController.text = selected.chatId;
          _updateBot.chatId = selected.chatId;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isInspecting = false);
      DialogManager.showErrorDialog(context, 'Error al consultar Telegram: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.bot == null ? 'Nuevo Bot de Telegram' : 'Editar Bot de Telegram';
    final writeCubit = context.read<WriteTelegramBotCubit>();

    return BlocListener<WriteTelegramBotCubit, WriteTelegramBotState>(
      bloc: writeCubit,
      listener: (context, state) async {
        if (state is WritingTelegramBot) {
          LoadingDialogManager.showLoadingDialog(context);
        }
        if (state is WriteTelegramBotError) {
          LoadingDialogManager.closeLoadingDialog(context);
          if (!context.mounted) return;
          DialogManager.showErrorDialog(context, state.message);
        }
        if (state is TelegramBotCreated) {
          LoadingDialogManager.closeLoadingDialog(context);
          await DialogManager.showInfoDialog(context, 'Bot guardado exitosamente');
          if (!context.mounted) return;
          Navigator.pop(context);
        }
        if (state is TelegramBotUpdated) {
          LoadingDialogManager.closeLoadingDialog(context);
          await DialogManager.showInfoDialog(context, 'Bot actualizado exitosamente');
          if (!context.mounted) return;
          Navigator.pop(context);
        }
      },
      child: SafeArea(
        child: Scaffold(
          appBar: AppBar(title: Text(title)),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final confirm = await DialogManager.confirmActionDialog(
                context,
                '¿Guardar cambios?',
              );
              if (confirm != true || !context.mounted) return;

              if (widget.bot == null) {
                final createBot = CreateTelegramBot.fromJson(_updateBot.toJson());
                await writeCubit.create(createBot);
              } else {
                await writeCubit.update(widget.bot!.id, _updateBot);
              }
            },
            label: const Text('Guardar'),
            icon: const Icon(Icons.save),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        initialValue: _updateBot.name,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del Bot',
                          prefixIcon: Icon(Icons.smart_toy_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Requerido';
                          }
                          return null;
                        },
                        onChanged: (value) => _updateBot.name = value.trim(),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: _updateBot.token,
                        obscureText: _obscureToken,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Token de BotFather',
                          prefixIcon: const Icon(Icons.vpn_key_outlined),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureToken ? Icons.visibility : Icons.visibility_off,
                            ),
                            onPressed: () {
                              setState(() => _obscureToken = !_obscureToken);
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Requerido';
                          }
                          return null;
                        },
                        onChanged: (value) => _updateBot.token = value.trim(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _chatIdController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Chat ID (Opcional)',
                                prefixIcon: Icon(Icons.forum_outlined),
                                helperText: 'Ej: -1001234567890 para grupos o canales',
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (value) {
                                final trimmed = value.trim();
                                _updateBot.chatId = trimmed.isEmpty ? null : trimmed;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: OutlinedButton.icon(
                              onPressed: _isInspecting ? null : _detectChats,
                              icon: _isInspecting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.search_rounded),
                              label: const Text('Detectar'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: _updateBot.description,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Descripción (Opcional)',
                          prefixIcon: Icon(Icons.notes_outlined),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          final trimmed = value.trim();
                          _updateBot.description = trimmed.isEmpty ? null : trimmed;
                        },
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        title: const Text('Activo'),
                        subtitle: const Text('Habilita o deshabilita el uso de este bot'),
                        value: _updateBot.isActive ?? true,
                        onChanged: (value) {
                          setState(() => _updateBot.isActive = value);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
