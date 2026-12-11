import 'package:service_manager_front/src/services/http_service.dart';
import 'package:service_manager_front/src/tools/http_tool.dart';

class VirtualCatalogApiKeysDataSource with HttpService {
  VirtualCatalogApiKeysDataSource._();
  static final VirtualCatalogApiKeysDataSource instance =
      VirtualCatalogApiKeysDataSource._();
  factory VirtualCatalogApiKeysDataSource() {
    return instance;
  }

  final _endpoint = '/virtual-catalog-api-keys';

  Future<Map<String, dynamic>> createApiKey(Map<String, dynamic> body) async {
    final uri = HttpTools.generateUri(_endpoint);
    return await postQuery(uri, body);
  }

  Future<Map<String, dynamic>> getAllApiKeys({String? servinId}) async {
    final uri = HttpTools.generateUri(
      _endpoint,
      queryParameters: servinId != null && servinId.isNotEmpty
          ? {'servinId': servinId}
          : null,
    );
    return await getQuery(uri);
  }

  Future<Map<String, dynamic>> syncApiKeysForServin(String servinId) async {
    final uri = HttpTools.generateUri('$_endpoint/sync/$servinId');
    return await postQuery(uri, {});
  }

  Future<Map<String, dynamic>> revokeApiKey(String keyId) async {
    final uri = HttpTools.generateUri('$_endpoint/$keyId/revoke');
    return await patchQuery(uri);
  }

  Future<Map<String, dynamic>> deleteApiKey(String keyId) async {
    final uri = HttpTools.generateUri('$_endpoint/$keyId');
    return await deleteQuery(uri);
  }
}
