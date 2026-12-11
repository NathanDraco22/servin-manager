class VirtualCatalogScope {
  const VirtualCatalogScope({
    required this.value,
    required this.label,
    required this.description,
  });

  final String value;
  final String label;
  final String description;

  static const List<VirtualCatalogScope> all = [
    VirtualCatalogScope(
      value: 'products:read',
      label: 'Productos (Lectura)',
      description: 'Consultar catálogo de productos',
    ),
    VirtualCatalogScope(
      value: 'products:write',
      label: 'Productos (Escritura)',
      description: 'Crear, editar y eliminar productos',
    ),
    VirtualCatalogScope(
      value: 'orders:create',
      label: 'Pedidos (Crear)',
      description: 'Registrar pedidos desde el catálogo',
    ),
    VirtualCatalogScope(
      value: 'orders:read',
      label: 'Pedidos (Lectura)',
      description: 'Consultar pedidos registrados',
    ),
    VirtualCatalogScope(
      value: 'orders:manage',
      label: 'Pedidos (Gestionar)',
      description: 'Actualizar estado o cancelar pedidos',
    ),
    VirtualCatalogScope(
      value: 'requests:create',
      label: 'Solicitudes (Crear)',
      description: 'Registrar solicitudes de citas',
    ),
    VirtualCatalogScope(
      value: 'requests:read',
      label: 'Solicitudes (Lectura)',
      description: 'Consultar solicitudes de citas',
    ),
    VirtualCatalogScope(
      value: 'requests:manage',
      label: 'Solicitudes (Gestionar)',
      description: 'Actualizar o gestionar solicitudes',
    ),
  ];

  static const List<String> cometaBoxPreset = [
    'products:read',
    'products:write',
    'orders:read',
    'orders:manage',
    'requests:read',
    'requests:manage',
  ];

  static const List<String> publicCatalogPreset = [
    'products:read',
    'orders:create',
    'requests:create',
  ];
}

class CreateVirtualCatalogApiKey {
  const CreateVirtualCatalogApiKey({
    required this.servinId,
    required this.name,
    required this.scopes,
    this.expiresAt,
  });

  final String servinId;
  final String name;
  final List<String> scopes;
  final int? expiresAt;

  Map<String, dynamic> toJson() {
    return {
      'servinId': servinId,
      'name': name,
      'scopes': scopes,
      if (expiresAt != null) 'expiresAt': expiresAt,
    };
  }
}

class VirtualCatalogApiKeyInDb {
  const VirtualCatalogApiKeyInDb({
    required this.id,
    required this.servinId,
    required this.servinNickname,
    required this.remoteKeyId,
    required this.name,
    required this.scopes,
    required this.rawKey,
    required this.maskedKey,
    required this.createdAt,
    this.expiresAt,
    this.revokedAt,
    this.lastUsedAt,
    this.updatedAt,
    this.isDeleted = false,
  });

  final String id;
  final String servinId;
  final String servinNickname;
  final String remoteKeyId;
  final String name;
  final List<String> scopes;
  final String rawKey;
  final String maskedKey;
  final int? expiresAt;
  final int? revokedAt;
  final int? lastUsedAt;
  final int createdAt;
  final int? updatedAt;
  final bool isDeleted;

  bool get isRevoked => revokedAt != null;

  bool get isExpired =>
      expiresAt != null &&
      DateTime.now().millisecondsSinceEpoch >= expiresAt!;

  bool get isUsable => !isDeleted && !isRevoked && !isExpired;

  factory VirtualCatalogApiKeyInDb.fromJson(Map<String, dynamic> json) {
    return VirtualCatalogApiKeyInDb(
      id: json['id'] as String,
      servinId: json['servinId'] as String,
      servinNickname: json['servinNickname'] as String? ?? '',
      remoteKeyId: json['remoteKeyId'] as String,
      name: json['name'] as String,
      scopes: List<String>.from(json['scopes'] as List? ?? const []),
      rawKey: json['rawKey'] as String,
      maskedKey: json['maskedKey'] as String,
      expiresAt: json['expiresAt'] as int?,
      revokedAt: json['revokedAt'] as int?,
      lastUsedAt: json['lastUsedAt'] as int?,
      createdAt: json['createdAt'] as int,
      updatedAt: json['updatedAt'] as int?,
      isDeleted: json['isDeleted'] as bool? ?? false,
    );
  }
}
