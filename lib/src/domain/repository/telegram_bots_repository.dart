import 'package:service_manager_front/src/data/data.dart';
import 'package:service_manager_front/src/domain/models/telegram_bots.dart';
import 'package:service_manager_front/src/domain/responses/list_responses.dart';
import 'package:service_manager_front/src/tools/reactive_repo/reactive_repository.dart';

class TelegramBotsRepository with ReactiveRepository<TelegramBotInDb> {
  final TelegramBotsDataSource telegramBotsDataSource;

  TelegramBotsRepository(this.telegramBotsDataSource);

  Future<TelegramBotInDb> createTelegramBot(CreateTelegramBot createBot) async {
    final result = await telegramBotsDataSource.createTelegramBot(createBot.toJson());
    final bot = TelegramBotInDb.fromJson(result);
    notifyItemCreated(bot);
    return bot;
  }

  Future<List<TelegramBotInDb>> getAllTelegramBots() async {
    final results = await telegramBotsDataSource.getAllTelegramBots();
    final response = ListResponse<TelegramBotInDb>.fromJson(
      results,
      TelegramBotInDb.fromJson,
    );
    return response.data;
  }

  Future<TelegramBotInDb?> getTelegramBotById(String botId) async {
    final result = await telegramBotsDataSource.getTelegramBotById(botId);
    if (result == null) return null;
    return TelegramBotInDb.fromJson(result);
  }

  Future<TelegramBotInDb?> updateTelegramBotById(
    String botId,
    UpdateTelegramBot bot,
  ) async {
    final result = await telegramBotsDataSource.updateTelegramBotById(
      botId,
      bot.toJson(),
    );
    if (result == null) return null;
    final updatedBot = TelegramBotInDb.fromJson(result);
    notifyItemUpdated(updatedBot);
    return updatedBot;
  }

  Future<TelegramBotInDb?> deleteTelegramBotById(String botId) async {
    final result = await telegramBotsDataSource.deleteTelegramBotById(botId);
    if (result == null) return null;
    final deletedBot = TelegramBotInDb.fromJson(result);
    notifyItemDeleted(deletedBot);
    return deletedBot;
  }

  Future<TelegramBotInspectResult> inspectByToken(String token) async {
    final result = await telegramBotsDataSource.inspectByToken(token);
    return TelegramBotInspectResult.fromJson(result);
  }

  Future<TelegramBotInspectResult> inspectById(String botId) async {
    final result = await telegramBotsDataSource.inspectById(botId);
    return TelegramBotInspectResult.fromJson(result);
  }
}
