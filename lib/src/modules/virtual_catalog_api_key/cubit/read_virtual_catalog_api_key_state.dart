part of 'read_virtual_catalog_api_key_cubit.dart';

sealed class ReadVirtualCatalogApiKeyState {}

final class ReadVirtualCatalogApiKeyInitial
    extends ReadVirtualCatalogApiKeyState {}

final class ReadVirtualCatalogApiKeyLoading
    extends ReadVirtualCatalogApiKeyState {}

class ReadVirtualCatalogApiKeySuccess extends ReadVirtualCatalogApiKeyState {
  final List<VirtualCatalogApiKeyInDb> items;
  final List<VirtualCatalogApiKeyInDb> newItems;
  final List<VirtualCatalogApiKeyInDb> updatedItems;

  ReadVirtualCatalogApiKeySuccess(
    this.items, {
    this.newItems = const [],
    this.updatedItems = const [],
  });
}

final class ReadVirtualCatalogApiKeyRefreshing
    extends ReadVirtualCatalogApiKeySuccess {
  ReadVirtualCatalogApiKeyRefreshing(
    super.items, {
    super.newItems,
    super.updatedItems,
  });

  factory ReadVirtualCatalogApiKeyRefreshing.fromSuccess(
    ReadVirtualCatalogApiKeySuccess success,
  ) =>
      ReadVirtualCatalogApiKeyRefreshing(
        success.items,
        newItems: success.newItems,
        updatedItems: success.updatedItems,
      );
}

final class ReadVirtualCatalogApiKeyError
    extends ReadVirtualCatalogApiKeyState {
  final String message;
  ReadVirtualCatalogApiKeyError(this.message);
}
