enum ServinType { neptuno, mercury, serum, cometabox }

enum ServinBillingCycle { monthly, annual }

class BaseServin {
  final String name;
  final String nickname;
  final String ownerName;
  final ServinType type;
  final String url;
  final bool isMultiBranch;
  final bool isUsingExpirationDate;
  final bool isActive;
  final bool isDemo;
  final int price;
  final int? paymentDate;
  final ServinBillingCycle billingCycle;
  final DateTime? nextPayment;

  BaseServin({
    required this.name,
    required this.nickname,
    required this.ownerName,
    required this.type,
    required this.url,
    this.isMultiBranch = false,
    this.isUsingExpirationDate = true,
    required this.isActive,
    this.isDemo = false,
    required this.price,
    this.paymentDate,
    this.billingCycle = ServinBillingCycle.monthly,
    this.nextPayment,
  });

  factory BaseServin.fromJson(Map<String, dynamic> json) => BaseServin(
    name: json['name'],
    nickname: json['nickname'],
    ownerName: json['ownerName'],
    type: ServinType.values.firstWhere((element) => element.name == json['type']),
    url: json['url'],
    isMultiBranch: json['isMultiBranch'] ?? false,
    isUsingExpirationDate: json['isUsingExpirationDate'] ?? true,
    isActive: json['isActive'],
    isDemo: json['isDemo'] ?? false,
    price: json['price'],
    paymentDate: json['paymentDate'],
    billingCycle: ServinBillingCycle.values.firstWhere(
      (e) => e.name == json['billingCycle'],
      orElse: () => ServinBillingCycle.monthly,
    ),
    nextPayment: json['nextPayment'] != null
        ? DateTime.fromMillisecondsSinceEpoch(json['nextPayment'])
        : null,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'nickname': nickname,
    'ownerName': ownerName,
    'type': type.name,
    'url': url,
    'isMultiBranch': isMultiBranch,
    'isUsingExpirationDate': isUsingExpirationDate,
    'isActive': isActive,
    'isDemo': isDemo,
    'price': price,
    'paymentDate': paymentDate,
    'billingCycle': billingCycle.name,
    'nextPayment': nextPayment?.millisecondsSinceEpoch,
  };
}

class CreateServin extends BaseServin {
  CreateServin({
    required super.name,
    required super.nickname,
    required super.ownerName,
    required super.type,
    required super.url,
    super.isMultiBranch,
    super.isUsingExpirationDate,
    required super.isActive,
    super.isDemo = false,
    required super.price,
    super.paymentDate,
    super.billingCycle = ServinBillingCycle.monthly,
    super.nextPayment,
  });

  factory CreateServin.fromJson(Map<String, dynamic> json) => CreateServin(
    name: json['name'],
    nickname: json['nickname'],
    ownerName: json['ownerName'],
    type: ServinType.values.firstWhere((element) => element.name == json['type']),
    url: json['url'],
    isMultiBranch: json['isMultiBranch'] ?? false,
    isUsingExpirationDate: json['isUsingExpirationDate'] ?? true,
    isActive: json['isActive'],
    isDemo: json['isDemo'] ?? false,
    price: json['price'],
    paymentDate: json['paymentDate'],
    billingCycle: ServinBillingCycle.values.firstWhere(
      (e) => e.name == json['billingCycle'],
      orElse: () => ServinBillingCycle.monthly,
    ),
    nextPayment: json['nextPayment'] != null
        ? DateTime.fromMillisecondsSinceEpoch(json['nextPayment'])
        : null,
  );
}

class UpdateServin {
  String? name;
  String? nickname;
  String? ownerName;
  ServinType? type;
  String? url;
  bool? isMultiBranch;
  bool? isUsingExpirationDate;
  bool? isActive;
  bool? isDemo;
  int? price;
  int? paymentDate;
  ServinBillingCycle? billingCycle;
  DateTime? nextPayment;

  UpdateServin({
    this.name,
    this.nickname,
    this.ownerName,
    this.type,
    this.url,
    this.isMultiBranch,
    this.isUsingExpirationDate,
    this.isActive,
    this.isDemo,
    this.price,
    this.paymentDate,
    this.billingCycle,
    this.nextPayment,
  });

  factory UpdateServin.fromJson(Map<String, dynamic> json) => UpdateServin(
    name: json['name'],
    nickname: json['nickname'],
    ownerName: json['ownerName'],
    type: ServinType.values.firstWhere((element) => element.name == json['type']),
    url: json['url'],
    isMultiBranch: json['isMultiBranch'] ?? false,
    isUsingExpirationDate: json['isUsingExpirationDate'] ?? true,
    isActive: json['isActive'] ?? true,
    isDemo: json['isDemo'],
    price: json['price'],
    paymentDate: json['paymentDate'],
    billingCycle: json['billingCycle'] != null
        ? ServinBillingCycle.values.firstWhere(
            (e) => e.name == json['billingCycle'],
            orElse: () => ServinBillingCycle.monthly,
          )
        : null,
    nextPayment: json['nextPayment'] != null
        ? DateTime.fromMillisecondsSinceEpoch(json['nextPayment'])
        : null,
  );

  Map<String, dynamic> toJson() {
    final data = {
      'name': name,
      'nickname': nickname,
      'ownerName': ownerName,
      'type': type?.name,
      'url': url,
      'isMultiBranch': isMultiBranch,
      'isUsingExpirationDate': isUsingExpirationDate,
      'isActive': isActive,
      'isDemo': isDemo,
      'price': price,
      'paymentDate': paymentDate,
      'billingCycle': billingCycle?.name,
      'nextPayment': nextPayment?.millisecondsSinceEpoch,
    };
    data.removeWhere((key, value) => value == null);
    return data;
  }
}

class ServinInDb extends BaseServin {
  final String id;
  final String apiKey;
  final DateTime createdAt;
  final DateTime? updatedAt;

  ServinInDb({
    required this.id,
    required this.apiKey,
    required super.name,
    required super.nickname,
    required super.ownerName,
    required super.type,
    required super.url,
    super.isMultiBranch,
    super.isUsingExpirationDate,
    required super.isActive,
    super.isDemo = false,
    required super.price,
    super.paymentDate,
    super.billingCycle = ServinBillingCycle.monthly,
    super.nextPayment,
    required this.createdAt,
    this.updatedAt,
  });

  factory ServinInDb.fromJson(Map<String, dynamic> json) => ServinInDb(
    id: json['id'],
    apiKey: json['apiKey'],
    name: json['name'],
    nickname: json['nickname'],
    ownerName: json['ownerName'],
    type: ServinType.values.firstWhere((element) => element.name == json['type']),
    url: json['url'],
    isMultiBranch: json['isMultiBranch'] ?? false,
    isUsingExpirationDate: json['isUsingExpirationDate'] ?? true,
    isActive: json['isActive'],
    isDemo: json['isDemo'] ?? false,
    price: json['price'],
    paymentDate: json['paymentDate'],
    billingCycle: ServinBillingCycle.values.firstWhere(
      (e) => e.name == json['billingCycle'],
      orElse: () => ServinBillingCycle.monthly,
    ),
    nextPayment: json['nextPayment'] != null
        ? DateTime.fromMillisecondsSinceEpoch(json['nextPayment'])
        : null,
    createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']),
    updatedAt: json['updatedAt'] != null ? DateTime.fromMillisecondsSinceEpoch(json['updatedAt']) : null,
  );

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    data.addAll({
      'id': id,
      'apiKey': apiKey,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
    });
    return data;
  }
}
