import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';

/// Saves and reads tokens from secure storage.
class TokenStorageService {
  TokenStorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String role,
  }) async {
    await _storage.write(key: AppConfig.accessTokenKey, value: accessToken);
    await _storage.write(key: AppConfig.refreshTokenKey, value: refreshToken);
    await _storage.write(key: AppConfig.userIdKey, value: userId);
    await _storage.write(key: AppConfig.userRoleKey, value: role);
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: AppConfig.accessTokenKey, value: accessToken);
    await _storage.write(key: AppConfig.refreshTokenKey, value: refreshToken);
  }

  Future<String?> getAccessToken() {
    return _storage.read(key: AppConfig.accessTokenKey);
  }

  Future<String?> getRefreshToken() {
    return _storage.read(key: AppConfig.refreshTokenKey);
  }

  Future<String?> getUserId() {
    return _storage.read(key: AppConfig.userIdKey);
  }

  Future<String?> getUserRole() {
    return _storage.read(key: AppConfig.userRoleKey);
  }

  Future<bool> hasAccessToken() async {
    final token = await getAccessToken();
    if (token == null) {
      return false;
    }
    if (token.isEmpty) {
      return false;
    }
    return true;
  }

  Future<void> clearSession() async {
    await _storage.delete(key: AppConfig.accessTokenKey);
    await _storage.delete(key: AppConfig.refreshTokenKey);
    await _storage.delete(key: AppConfig.userIdKey);
    await _storage.delete(key: AppConfig.userRoleKey);
  }
}
