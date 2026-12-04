import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:service_manager_front/src/domain/models/telegram_bots.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';
import 'package:service_manager_front/src/modules/telegram_bot/cubit/read_telegram_bot_cubit.dart';
import 'package:service_manager_front/src/modules/telegram_bot/cubit/write_telegram_bot_cubit.dart';
import 'package:service_manager_front/src/modules/telegram_bot/view/dialogs/telegram_bot_editor_dialog.dart';
import 'package:service_manager_front/src/modules/telegram_bot/view/dialogs/telegram_bot_viewer_dialog.dart';
import 'package:service_manager_front/widgets/dialogs/dialog_manager.dart';

class TelegramBotScreen extends StatelessWidget {
  const TelegramBotScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.read<TelegramBotsRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ReadTelegramBotCubit(telegramBotsRepository: repo)..getAll(),
        ),
        BlocProvider(
          create: (_) => WriteTelegramBotCubit(telegramBotsRepository: repo),
        ),
      ],
      child: const _RootScaffold(),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          title: const Text('Telegram Bots'),
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Recargar',
              onPressed: () => context.read<ReadTelegramBotCubit>().getAll(),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => showTelegramBotEditorDialog(context),
          icon: const Icon(Icons.add),
          label: const Text('Nuevo Bot'),
        ),
        body: const _Body(),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  String _maskToken(String token) {
    if (token.length <= 10) return '••••••••••';
    return '${token.substring(0, 6)}••••••${token.substring(token.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReadTelegramBotCubit, ReadTelegramBotState>(
      builder: (context, state) {
        if (state is ReadTelegramBotLoading || state is ReadTelegramBotInitial) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is ReadTelegramBotError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text('Error: ${state.message}', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<ReadTelegramBotCubit>().getAll(),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }

        state as ReadTelegramBotSuccess;
        final bots = state.items;

        if (bots.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.smart_toy_outlined, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  'No hay bots de Telegram registrados aún',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => showTelegramBotEditorDialog(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Registrar Primer Bot'),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => context.read<ReadTelegramBotCubit>().getAll(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                itemCount: bots.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final bot = bots[index];
                  return _BotCard(
                    bot: bot,
                    maskedToken: _maskToken(bot.token),
                    onTap: () => showTelegramBotViewerDialog(context, bot: bot),
                    onEdit: () => showTelegramBotEditorDialog(context, bot: bot),
                    onDelete: () async {
                      final confirm = await DialogManager.confirmActionDialog(
                        context,
                        '¿Eliminar el bot "${bot.name}"?',
                      );
                      if (confirm == true && context.mounted) {
                        await context.read<WriteTelegramBotCubit>().delete(bot.id);
                      }
                    },
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BotCard extends StatelessWidget {
  const _BotCard({
    required this.bot,
    required this.maskedToken,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final TelegramBotInDb bot;
  final String maskedToken;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: (bot.isActive ? Colors.lightBlue : Colors.grey).withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.smart_toy_rounded,
            color: bot.isActive ? Colors.lightBlue.shade700 : Colors.grey.shade600,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                bot.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: bot.isActive ? Colors.green.shade50 : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                bot.isActive ? 'ACTIVO' : 'INACTIVO',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: bot.isActive ? Colors.green.shade800 : Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Token: $maskedToken', style: const TextStyle(fontSize: 12)),
              if (bot.chatId != null && bot.chatId!.isNotEmpty)
                Text('Chat ID: ${bot.chatId}', style: const TextStyle(fontSize: 12)),
              if (bot.description != null && bot.description!.isNotEmpty)
                Text(
                  bot.description!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') onEdit();
            if (value == 'delete') onDelete();
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Editar')),
            PopupMenuItem(
              value: 'delete',
              child: Text('Eliminar', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
