import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:service_manager_front/src/domain/models/telegram_bots.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';
import 'package:service_manager_front/src/tools/reactive_repo/reactive_repository.dart';

part 'read_telegram_bot_state.dart';

class ReadTelegramBotCubit extends Cubit<ReadTelegramBotState> {
  ReadTelegramBotCubit({required this.telegramBotsRepository})
      : super(ReadTelegramBotInitial()) {
    _subscription = telegramBotsRepository.eventStream.listen((event) {
      if (event is RepoItemCreated<TelegramBotInDb>) markBotCreated(event.item);
      if (event is RepoItemUpdated<TelegramBotInDb>) markBotUpdated(event.item);
      if (event is RepoItemDeleted<TelegramBotInDb>) markBotDeleted(event.item);
    });
  }

  final TelegramBotsRepository telegramBotsRepository;
  late final StreamSubscription<RepoEvent<TelegramBotInDb>> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }

  Future<void> getAll() async {
    final currentState = state;
    if (currentState is ReadTelegramBotSuccess) {
      emit(ReadTelegramBotRefreshing.fromSuccess(currentState));
    } else {
      emit(ReadTelegramBotLoading());
    }
    try {
      final items = await telegramBotsRepository.getAllTelegramBots();
      if (isClosed) return;
      emit(ReadTelegramBotSuccess(items));
    } catch (error) {
      if (isClosed) return;
      emit(ReadTelegramBotError(error.toString()));
    }
  }

  Future<void> getById(String botId) async {
    emit(ReadTelegramBotLoading());
    try {
      final item = await telegramBotsRepository.getTelegramBotById(botId);
      if (isClosed) return;
      if (item == null) {
        emit(ReadTelegramBotError('Bot de Telegram no encontrado'));
        return;
      }
      emit(ReadTelegramBotSuccess([item]));
    } catch (error) {
      if (isClosed) return;
      emit(ReadTelegramBotError(error.toString()));
    }
  }

  void markBotCreated(TelegramBotInDb item) {
    final currentState = state;
    if (currentState is ReadTelegramBotSuccess) {
      final items = [item, ...currentState.items.where((u) => u.id != item.id)];
      final newItems = [...currentState.newItems, item];
      emit(ReadTelegramBotSuccess(
        items,
        newItems: newItems,
        updatedItems: currentState.updatedItems,
      ));
    }
  }

  void markBotUpdated(TelegramBotInDb item) {
    final currentState = state;
    if (currentState is ReadTelegramBotSuccess) {
      final items = currentState.items.map((u) => u.id == item.id ? item : u).toList();
      final updatedItems = [...currentState.updatedItems, item];
      emit(ReadTelegramBotSuccess(
        items,
        newItems: currentState.newItems,
        updatedItems: updatedItems,
      ));
    }
  }

  void markBotDeleted(TelegramBotInDb item) {
    final currentState = state;
    if (currentState is ReadTelegramBotSuccess) {
      final items = currentState.items.where((u) => u.id != item.id).toList();
      emit(ReadTelegramBotSuccess(
        items,
        newItems: currentState.newItems,
        updatedItems: currentState.updatedItems,
      ));
    }
  }
}
