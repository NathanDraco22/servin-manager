import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:service_manager_front/src/domain/models/virtual_catalog_api_keys.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';

part 'write_virtual_catalog_api_key_state.dart';

class WriteVirtualCatalogApiKeyCubit
    extends Cubit<WriteVirtualCatalogApiKeyState> {
  WriteVirtualCatalogApiKeyCubit({required this.apiKeysRepository})
      : super(WriteVirtualCatalogApiKeyInitial());

  final VirtualCatalogApiKeysRepository apiKeysRepository;

  Future<void> create(CreateVirtualCatalogApiKey dto) async {
    emit(WritingVirtualCatalogApiKey());
    try {
      final item = await apiKeysRepository.createApiKey(dto);
      if (isClosed) return;
      emit(VirtualCatalogApiKeyCreated(item));
      emit(WriteVirtualCatalogApiKeyInitial());
    } catch (error) {
      if (isClosed) return;
      emit(WriteVirtualCatalogApiKeyError(error.toString()));
    }
  }

  Future<void> sync(String servinId) async {
    emit(WritingVirtualCatalogApiKey());
    try {
      final items = await apiKeysRepository.syncApiKeysForServin(servinId);
      if (isClosed) return;
      emit(VirtualCatalogApiKeysSynced(items));
      emit(WriteVirtualCatalogApiKeyInitial());
    } catch (error) {
      if (isClosed) return;
      emit(WriteVirtualCatalogApiKeyError(error.toString()));
    }
  }

  Future<void> revoke(String keyId) async {
    emit(WritingVirtualCatalogApiKey());
    try {
      final item = await apiKeysRepository.revokeApiKey(keyId);
      if (isClosed) return;
      emit(VirtualCatalogApiKeyRevoked(item));
      emit(WriteVirtualCatalogApiKeyInitial());
    } catch (error) {
      if (isClosed) return;
      emit(WriteVirtualCatalogApiKeyError(error.toString()));
    }
  }

  Future<void> delete(String keyId) async {
    emit(WritingVirtualCatalogApiKey());
    try {
      final item = await apiKeysRepository.deleteApiKey(keyId);
      if (isClosed) return;
      emit(VirtualCatalogApiKeyDeleted(item));
      emit(WriteVirtualCatalogApiKeyInitial());
    } catch (error) {
      if (isClosed) return;
      emit(WriteVirtualCatalogApiKeyError(error.toString()));
    }
  }
}
