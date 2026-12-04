part of 'write_telegram_bot_cubit.dart';

sealed class WriteTelegramBotState {}

final class WriteTelegramBotInitial extends WriteTelegramBotState {}

final class WritingTelegramBot extends WriteTelegramBotState {}

sealed class WriteTelegramBotSuccess extends WriteTelegramBotState {
  final TelegramBotInDb item;
  WriteTelegramBotSuccess(this.item);
}

final class TelegramBotCreated extends WriteTelegramBotSuccess {
  TelegramBotCreated(super.item);
}

final class TelegramBotUpdated extends WriteTelegramBotSuccess {
  TelegramBotUpdated(super.item);
}

final class TelegramBotDeleted extends WriteTelegramBotSuccess {
  TelegramBotDeleted(super.item);
}

final class WriteTelegramBotError extends WriteTelegramBotState {
  final String message;
  WriteTelegramBotError(this.message);
}
