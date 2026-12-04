import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:service_manager_front/src/domain/models/telegram_bots.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';

part 'write_telegram_bot_state.dart';

class WriteTelegramBotCubit extends Cubit<WriteTelegramBotState> {
  WriteTelegramBotCubit({required this.telegramBotsRepository})
      : super(WriteTelegramBotInitial());

  final TelegramBotsRepository telegramBotsRepository;

  Future<void> create(CreateTelegramBot createBot) async {
    emit(WritingTelegramBot());
    try {
      final item = await telegramBotsRepository.createTelegramBot(createBot);
      emit(TelegramBotCreated(item));
      emit(WriteTelegramBotInitial());
    } catch (error) {
      emit(WriteTelegramBotError(error.toString()));
    }
  }

  Future<void> update(String botId, UpdateTelegramBot bot) async {
    emit(WritingTelegramBot());
    try {
      final item = await telegramBotsRepository.updateTelegramBotById(botId, bot);
      emit(TelegramBotUpdated(item!));
      emit(WriteTelegramBotInitial());
    } catch (error) {
      emit(WriteTelegramBotError(error.toString()));
    }
  }

  Future<void> delete(String botId) async {
    emit(WritingTelegramBot());
    try {
      final item = await telegramBotsRepository.deleteTelegramBotById(botId);
      emit(TelegramBotDeleted(item!));
      emit(WriteTelegramBotInitial());
    } catch (error) {
      emit(WriteTelegramBotError(error.toString()));
    }
  }
}
