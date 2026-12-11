import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:service_manager_front/src/domain/models/virtual_catalog_api_keys.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';
import 'package:service_manager_front/src/tools/reactive_repo/reactive_repository.dart';

part 'read_virtual_catalog_api_key_state.dart';

class ReadVirtualCatalogApiKeyCubit
    extends Cubit<ReadVirtualCatalogApiKeyState> {
  ReadVirtualCatalogApiKeyCubit({
    required this.apiKeysRepository,
    this.servinIdFilter,
  }) : super(ReadVirtualCatalogApiKeyInitial()) {
    _subscription = apiKeysRepository.eventStream.listen((event) {
      if (event is RepoItemCreated<VirtualCatalogApiKeyInDb>) {
        if (servinIdFilter == null || event.item.servinId == servinIdFilter) {
          _markCreated(event.item);
        }
      }
      if (event is RepoItemUpdated<VirtualCatalogApiKeyInDb>) {
        _markUpdated(event.item);
      }
      if (event is RepoItemDeleted<VirtualCatalogApiKeyInDb>) {
        _markDeleted(event.item);
      }
    });
  }

  final VirtualCatalogApiKeysRepository apiKeysRepository;
  String? servinIdFilter;
  late final StreamSubscription<RepoEvent<VirtualCatalogApiKeyInDb>>
      _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }

  Future<void> getAll({String? servinId}) async {
    servinIdFilter = servinId;
    final currentState = state;
    if (currentState is ReadVirtualCatalogApiKeySuccess) {
      emit(ReadVirtualCatalogApiKeyRefreshing.fromSuccess(currentState));
    } else {
      emit(ReadVirtualCatalogApiKeyLoading());
    }

    try {
      final items = await apiKeysRepository.getAllApiKeys(servinId: servinId);
      if (isClosed) return;
      emit(ReadVirtualCatalogApiKeySuccess(items));
    } catch (error) {
      if (isClosed) return;
      emit(ReadVirtualCatalogApiKeyError(error.toString()));
    }
  }

  void _markCreated(VirtualCatalogApiKeyInDb item) {
    final currentState = state;
    if (currentState is ReadVirtualCatalogApiKeySuccess) {
      final items = [item, ...currentState.items.where((e) => e.id != item.id)];
      final newItems = [...currentState.newItems, item];
      emit(ReadVirtualCatalogApiKeySuccess(
        items,
        newItems: newItems,
        updatedItems: currentState.updatedItems,
      ));
    }
  }

  void _markUpdated(VirtualCatalogApiKeyInDb item) {
    final currentState = state;
    if (currentState is ReadVirtualCatalogApiKeySuccess) {
      final items =
          currentState.items.map((e) => e.id == item.id ? item : e).toList();
      final updatedItems = [...currentState.updatedItems, item];
      emit(ReadVirtualCatalogApiKeySuccess(
        items,
        newItems: currentState.newItems,
        updatedItems: updatedItems,
      ));
    }
  }

  void _markDeleted(VirtualCatalogApiKeyInDb item) {
    final currentState = state;
    if (currentState is ReadVirtualCatalogApiKeySuccess) {
      final items =
          currentState.items.where((e) => e.id != item.id).toList();
      emit(ReadVirtualCatalogApiKeySuccess(
        items,
        newItems: currentState.newItems,
        updatedItems: currentState.updatedItems,
      ));
    }
  }
}
