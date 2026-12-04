import 'package:flutter_test/flutter_test.dart';
import 'package:service_manager_front/src/data/auths_data_source.dart';
import 'package:service_manager_front/src/domain/models/users.dart';
import 'package:service_manager_front/src/domain/repository/auths_repository.dart';
import 'package:service_manager_front/src/services/exceptions/http_exceptions.dart';
import 'package:service_manager_front/src/services/session_storage.dart';

class _InMemoryStorage implements KeyValueStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

class _FakeAuthsDataSource implements AuthsDataSource {
  bool failRefreshUnauthorized = false;

  @override
  Future<Map<String, dynamic>> getQuery(Uri url, {Map<String, String>? headers}) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> postQuery(Uri url, Map<String, dynamic> body, {Map<String, String>? headers}) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> putQuery(Uri url, Map<String, dynamic> body, {Map<String, String>? headers}) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> patchQuery(Uri url, {Map<String, dynamic>? body, Map<String, String>? headers}) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> deleteQuery(Uri url, {Map<String, String>? headers}) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> multipartQuery(
    Uri url,
    dynamic bytes, {
    String fileName = '',
    String mediaType = 'image/jpeg',
    Map<String, String>? headers,
  }) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> login(String username, String password) async => {
        'user': {
          'id': 'u-1',
          'username': username,
          'password': '***',
          'isActive': true,
          'createdAt': 1700000000000,
        },
        'accessToken': 'access-1',
        'refreshToken': 'refresh-1',
      };

  @override
  Future<Map<String, dynamic>> refreshToken(String refreshToken) async {
    if (failRefreshUnauthorized) {
      throw UnauthorizedException({'detail': 'expired'});
    }
    return {
      'user': {
        'id': 'u-1',
        'username': 'admin',
        'password': '***',
        'isActive': true,
        'createdAt': 1700000000000,
      },
      'accessToken': 'access-2',
      'refreshToken': 'refresh-2',
    };
  }
}

void main() {
  test('SessionStorage saves, restores and clears tokens and user', () async {
    final store = _InMemoryStorage();
    final session = SessionStorage.forTesting(store);

    expect(session.hasSession, isFalse);

    final user = UserInDb(
      id: 'u-1',
      username: 'admin',
      password: '***',
      createdAt: 1700000000000,
    );

    await session.saveSession(
      accessToken: 'acc-123',
      refreshToken: 'ref-456',
      user: user,
    );

    final restored = SessionStorage.forTesting(store);
    await restored.init();

    expect(restored.hasSession, isTrue);
    expect(restored.accessToken, 'acc-123');
    expect(restored.refreshToken, 'ref-456');
    expect(restored.currentUser?.username, 'admin');

    await restored.clearSession();
    expect(restored.hasSession, isFalse);
    expect(restored.accessToken, isNull);
  });

  test('AuthsRepository persists on login, refreshes, and clears on 401/logout', () async {
    final store = _InMemoryStorage();
    final session = SessionStorage.forTesting(store);
    final ds = _FakeAuthsDataSource();
    final repo = AuthsRepository(ds, sessionStorage: session);

    final loginRes = await repo.login('admin', 'secret');
    expect(loginRes.accessToken, 'access-1');
    expect(session.accessToken, 'access-1');
    expect(session.refreshToken, 'refresh-1');

    final refreshed = await repo.refreshSession();
    expect(refreshed?.accessToken, 'access-2');
    expect(session.accessToken, 'access-2');
    expect(session.refreshToken, 'refresh-2');

    ds.failRefreshUnauthorized = true;
    final expired = await repo.refreshSession();
    expect(expired, isNull);
    expect(session.hasSession, isFalse);

    await repo.login('admin', 'secret');
    expect(session.hasSession, isTrue);
    await repo.logout();
    expect(session.hasSession, isFalse);
  });
}
