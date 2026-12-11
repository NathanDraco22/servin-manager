part of 'write_virtual_catalog_api_key_cubit.dart';

sealed class WriteVirtualCatalogApiKeyState {}

final class WriteVirtualCatalogApiKeyInitial
    extends WriteVirtualCatalogApiKeyState {}

final class WritingVirtualCatalogApiKey
    extends WriteVirtualCatalogApiKeyState {}

final class VirtualCatalogApiKeyCreated
    extends WriteVirtualCatalogApiKeyState {
  final VirtualCatalogApiKeyInDb item;
  VirtualCatalogApiKeyCreated(this.item);
}

final class VirtualCatalogApiKeyRevoked
    extends WriteVirtualCatalogApiKeyState {
  final VirtualCatalogApiKeyInDb item;
  VirtualCatalogApiKeyRevoked(this.item);
}

final class VirtualCatalogApiKeyDeleted
    extends WriteVirtualCatalogApiKeyState {
  final VirtualCatalogApiKeyInDb item;
  VirtualCatalogApiKeyDeleted(this.item);
}

final class VirtualCatalogApiKeysSynced
    extends WriteVirtualCatalogApiKeyState {
  final List<VirtualCatalogApiKeyInDb> items;
  VirtualCatalogApiKeysSynced(this.items);
}

final class WriteVirtualCatalogApiKeyError
    extends WriteVirtualCatalogApiKeyState {
  final String message;
  WriteVirtualCatalogApiKeyError(this.message);
}
