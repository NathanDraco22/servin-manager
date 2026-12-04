import 'package:service_manager_front/src/services/http_service.dart';
import 'package:service_manager_front/src/tools/http_tool.dart';

class TelegramBotsDataSource with HttpService {
  TelegramBotsDataSource._();
  static final TelegramBotsDataSource instance = TelegramBotsDataSource._();
  factory TelegramBotsDataSource() {
    return instance;
  }

  final _endpoint = "/telegram-bots";

  Future<Map<String, dynamic>> createTelegramBot(Map<String, dynamic> bot) async {
    final uri = HttpTools.generateUri(_endpoint);
    return await postQuery(uri, bot);
  }

  Future<Map<String, dynamic>> getAllTelegramBots() async {
    final uri = HttpTools.generateUri(_endpoint);
    return await getQuery(uri);
  }

  Future<Map<String, dynamic>?> getTelegramBotById(String botId) async {
    final uri = HttpTools.generateUri("$_endpoint/$botId");
    return await getQuery(uri);
  }

  Future<Map<String, dynamic>?> updateTelegramBotById(
    String botId,
    Map<String, dynamic> bot,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/$botId");
    return await patchQuery(uri, body: bot);
  }

  Future<Map<String, dynamic>?> deleteTelegramBotById(String botId) async {
    final uri = HttpTools.generateUri("$_endpoint/$botId");
    return await deleteQuery(uri);
  }

  Future<Map<String, dynamic>> inspectByToken(String token) async {
    final uri = HttpTools.generateUri("$_endpoint/inspect");
    return await postQuery(uri, {'token': token});
  }

  Future<Map<String, dynamic>> inspectById(String botId) async {
    final uri = HttpTools.generateUri("$_endpoint/$botId/inspect");
    return await getQuery(uri);
  }
}
