import 'package:service_manager_front/src/data/data.dart';
import 'package:service_manager_front/src/domain/models/virtual_catalog_api_keys.dart';
import 'package:service_manager_front/src/domain/responses/list_responses.dart';
import 'package:service_manager_front/src/tools/reactive_repo/reactive_repository.dart';

class VirtualCatalogApiKeysRepository
    with ReactiveRepository<VirtualCatalogApiKeyInDb> {
  final VirtualCatalogApiKeysDataSource dataSource;

  VirtualCatalogApiKeysRepository(this.dataSource);

  Future<VirtualCatalogApiKeyInDb> createApiKey(
    CreateVirtualCatalogApiKey dto,
  ) async {
    final result = await dataSource.createApiKey(dto.toJson());
    final item = VirtualCatalogApiKeyInDb.fromJson(result);
    notifyItemCreated(item);
    return item;
  }

  Future<List<VirtualCatalogApiKeyInDb>> getAllApiKeys({
    String? servinId,
  }) async {
    final result = await dataSource.getAllApiKeys(servinId: servinId);
    final response = ListResponse<VirtualCatalogApiKeyInDb>.fromJson(
      result,
      VirtualCatalogApiKeyInDb.fromJson,
    );
    return response.data;
  }

  Future<List<VirtualCatalogApiKeyInDb>> syncApiKeysForServin(
    String servinId,
  ) async {
    final result = await dataSource.syncApiKeysForServin(servinId);
    final response = ListResponse<VirtualCatalogApiKeyInDb>.fromJson(
      result,
      VirtualCatalogApiKeyInDb.fromJson,
    );
    for (final item in response.data) {
      notifyItemUpdated(item);
    }
    return response.data;
  }

  Future<VirtualCatalogApiKeyInDb> revokeApiKey(String keyId) async {
    final result = await dataSource.revokeApiKey(keyId);
    final item = VirtualCatalogApiKeyInDb.fromJson(result);
    notifyItemUpdated(item);
    return item;
  }

  Future<VirtualCatalogApiKeyInDb> deleteApiKey(String keyId) async {
    final result = await dataSource.deleteApiKey(keyId);
    final item = VirtualCatalogApiKeyInDb.fromJson(result);
    notifyItemDeleted(item);
    return item;
  }
}
