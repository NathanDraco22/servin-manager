class BaseTelegramBot {
  final String name;
  final String token;
  final String? chatId;
  final String? description;
  final bool isActive;

  BaseTelegramBot({
    required this.name,
    required this.token,
    this.chatId,
    this.description,
    this.isActive = true,
  });

  factory BaseTelegramBot.fromJson(Map<String, dynamic> json) => BaseTelegramBot(
    name: json['name'],
    token: json['token'],
    chatId: json['chatId'],
    description: json['description'],
    isActive: json['isActive'] ?? true,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'token': token,
    'chatId': chatId,
    'description': description,
    'isActive': isActive,
  };
}

class CreateTelegramBot extends BaseTelegramBot {
  CreateTelegramBot({
    required super.name,
    required super.token,
    super.chatId,
    super.description,
    super.isActive = true,
  });

  factory CreateTelegramBot.fromJson(Map<String, dynamic> json) => CreateTelegramBot(
    name: json['name'],
    token: json['token'],
    chatId: json['chatId'],
    description: json['description'],
    isActive: json['isActive'] ?? true,
  );
}

class UpdateTelegramBot {
  String? name;
  String? token;
  String? chatId;
  String? description;
  bool? isActive;

  UpdateTelegramBot({
    this.name,
    this.token,
    this.chatId,
    this.description,
    this.isActive,
  });

  factory UpdateTelegramBot.fromJson(Map<String, dynamic> json) => UpdateTelegramBot(
    name: json['name'],
    token: json['token'],
    chatId: json['chatId'],
    description: json['description'],
    isActive: json['isActive'],
  );

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'name': name,
      'token': token,
      'chatId': chatId,
      'description': description,
      'isActive': isActive,
    };
    data.removeWhere((key, value) => value == null);
    return data;
  }
}

class TelegramBotInDb extends BaseTelegramBot {
  final String id;
  final DateTime createdAt;
  final DateTime? updatedAt;

  TelegramBotInDb({
    required this.id,
    required super.name,
    required super.token,
    super.chatId,
    super.description,
    super.isActive = true,
    required this.createdAt,
    this.updatedAt,
  });

  factory TelegramBotInDb.fromJson(Map<String, dynamic> json) => TelegramBotInDb(
    id: json['id'],
    name: json['name'],
    token: json['token'],
    chatId: json['chatId'],
    description: json['description'],
    isActive: json['isActive'] ?? true,
    createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']),
    updatedAt: json['updatedAt'] != null
        ? DateTime.fromMillisecondsSinceEpoch(json['updatedAt'])
        : null,
  );

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    data.addAll({
      'id': id,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
    });
    return data;
  }
}

class DetectedTelegramChat {
  final String chatId;
  final String title;
  final String type;
  final String? username;

  DetectedTelegramChat({
    required this.chatId,
    required this.title,
    required this.type,
    this.username,
  });

  factory DetectedTelegramChat.fromJson(Map<String, dynamic> json) =>
      DetectedTelegramChat(
        chatId: json['chatId'].toString(),
        title: json['title'] ?? '',
        type: json['type'] ?? 'unknown',
        username: json['username'],
      );
}

class TelegramBotInspectResult {
  final bool ok;
  final String? botUsername;
  final String? botName;
  final List<DetectedTelegramChat> chats;
  final String? warning;

  TelegramBotInspectResult({
    required this.ok,
    this.botUsername,
    this.botName,
    this.chats = const [],
    this.warning,
  });

  factory TelegramBotInspectResult.fromJson(Map<String, dynamic> json) =>
      TelegramBotInspectResult(
        ok: json['ok'] ?? false,
        botUsername: json['botUsername'],
        botName: json['botName'],
        chats: (json['chats'] as List<dynamic>? ?? [])
            .map((e) => DetectedTelegramChat.fromJson(e as Map<String, dynamic>))
            .toList(),
        warning: json['warning'],
      );
}
