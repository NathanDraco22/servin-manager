part of 'read_telegram_bot_cubit.dart';

sealed class ReadTelegramBotState {}

final class ReadTelegramBotInitial extends ReadTelegramBotState {}

final class ReadTelegramBotLoading extends ReadTelegramBotState {}

class ReadTelegramBotSuccess extends ReadTelegramBotState {
  final List<TelegramBotInDb> items;
  List<TelegramBotInDb> newItems;
  List<TelegramBotInDb> updatedItems;

  ReadTelegramBotSuccess(
    this.items, {
    this.newItems = const [],
    this.updatedItems = const [],
  });
}

final class ReadTelegramBotRefreshing extends ReadTelegramBotSuccess {
  ReadTelegramBotRefreshing(
    super.items, {
    super.newItems,
    super.updatedItems,
  });

  factory ReadTelegramBotRefreshing.fromSuccess(
    ReadTelegramBotSuccess success,
  ) =>
      ReadTelegramBotRefreshing(
        success.items,
        newItems: success.newItems,
        updatedItems: success.updatedItems,
      );
}

final class ReadTelegramBotError extends ReadTelegramBotState {
  final String message;
  ReadTelegramBotError(this.message);
}
