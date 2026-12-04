import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:service_manager_front/src/domain/models/users.dart';

abstract class KeyValueStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureKeyValueStorage implements KeyValueStorage {
  SecureKeyValueStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class SessionStorage {
  SessionStorage._([KeyValueStorage? storage])
      : _storage = storage ?? SecureKeyValueStorage();

  static final SessionStorage instance = SessionStorage._();

  factory SessionStorage.forTesting(KeyValueStorage storage) =>
      SessionStorage._(storage);

  static const _accessTokenKey = 'sm_access_token';
  static const _refreshTokenKey = 'sm_refresh_token';
  static const _userKey = 'sm_user';

  final KeyValueStorage _storage;

  String? _accessToken;
  String? _refreshToken;
  UserInDb? _currentUser;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  UserInDb? get currentUser => _currentUser;
  bool get hasSession =>
      (_accessToken != null && _accessToken!.isNotEmpty) ||
      (_refreshToken != null && _refreshToken!.isNotEmpty);

  Future<void> init() async {
    _accessToken = await _storage.read(_accessTokenKey);
    _refreshToken = await _storage.read(_refreshTokenKey);
    final rawUser = await _storage.read(_userKey);
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        _currentUser = UserInDb.fromJson(
          jsonDecode(rawUser) as Map<String, dynamic>,
        );
      } catch (_) {
        _currentUser = null;
      }
    } else {
      _currentUser = null;
    }
  }

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required UserInDb user,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _currentUser = user;

    await Future.wait([
      _storage.write(_accessTokenKey, accessToken),
      _storage.write(_refreshTokenKey, refreshToken),
      _storage.write(_userKey, jsonEncode(user.toJson())),
    ]);
  }

  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _currentUser = null;

    await Future.wait([
      _storage.delete(_accessTokenKey),
      _storage.delete(_refreshTokenKey),
      _storage.delete(_userKey),
    ]);
  }
}
