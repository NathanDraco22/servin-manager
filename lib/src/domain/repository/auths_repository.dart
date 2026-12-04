import 'package:service_manager_front/src/data/data.dart';
import 'package:service_manager_front/src/domain/models/users.dart';
import 'package:service_manager_front/src/services/exceptions/http_exceptions.dart';
import 'package:service_manager_front/src/services/session_storage.dart';

class LoginResult {
  final UserInDb user;
  final String accessToken;
  final String refreshToken;

  LoginResult({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });
}

class AuthsRepository {
  final AuthsDataSource authsDataSource;
  final SessionStorage sessionStorage;

  AuthsRepository(
    this.authsDataSource, {
    SessionStorage? sessionStorage,
  }) : sessionStorage = sessionStorage ?? SessionStorage.instance;

  Future<LoginResult> login(String username, String password) async {
    final result = await authsDataSource.login(username, password);
    final loginResult = _parseAndSave(result);
    await sessionStorage.saveSession(
      accessToken: loginResult.accessToken,
      refreshToken: loginResult.refreshToken,
      user: loginResult.user,
    );
    return loginResult;
  }

  Future<LoginResult?> refreshSession() async {
    final currentRefresh = sessionStorage.refreshToken;
    if (currentRefresh == null || currentRefresh.isEmpty) {
      return null;
    }

    try {
      final result = await authsDataSource.refreshToken(currentRefresh);
      final loginResult = _parseAndSave(result);
      await sessionStorage.saveSession(
        accessToken: loginResult.accessToken,
        refreshToken: loginResult.refreshToken,
        user: loginResult.user,
      );
      return loginResult;
    } on UnauthorizedException {
      await sessionStorage.clearSession();
      return null;
    } on ForbiddenException {
      await sessionStorage.clearSession();
      return null;
    } on BadRequestException {
      await sessionStorage.clearSession();
      return null;
    }
  }

  Future<void> logout() async {
    await sessionStorage.clearSession();
  }

  LoginResult _parseAndSave(Map<String, dynamic> result) {
    final user = UserInDb.fromJson(result['user']);
    final accessToken = result['accessToken'] as String;
    final refreshToken = result['refreshToken'] as String;

    return LoginResult(
      user: user,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }
}
