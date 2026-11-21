import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';
import 'incoming_call_android.dart';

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
    await IncomingCallAndroid.syncSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: userId,
    );
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: AppConfig.accessTokenKey, value: accessToken);
    await _storage.write(key: AppConfig.refreshTokenKey, value: refreshToken);
    final userId = await getUserId();
    if (userId != null && userId.isNotEmpty) {
      await IncomingCallAndroid.syncSession(
        accessToken: accessToken,
        refreshToken: refreshToken,
        userId: userId,
      );
    }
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

  Future<String> getOrCreateDeviceId() async {
    final existing = await getDeviceId();
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final created = _newDeviceId();
    await _storage.write(key: AppConfig.deviceIdKey, value: created);
    return created;
  }

  Future<String?> getDeviceId() {
    return _storage.read(key: AppConfig.deviceIdKey);
  }

  Future<void> saveLastFcmToken(String token) {
    return _storage.write(key: AppConfig.lastFcmTokenKey, value: token);
  }

  Future<String?> getLastFcmToken() {
    return _storage.read(key: AppConfig.lastFcmTokenKey);
  }

  Future<void> saveLastVoipToken(String token) {
    return _storage.write(key: AppConfig.lastVoipTokenKey, value: token);
  }

  Future<String?> getLastVoipToken() {
    return _storage.read(key: AppConfig.lastVoipTokenKey);
  }

  Future<void> clearLastFcmToken() {
    return _storage.delete(key: AppConfig.lastFcmTokenKey);
  }

  Future<void> clearLastVoipToken() {
    return _storage.delete(key: AppConfig.lastVoipTokenKey);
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
    await _storage.delete(key: AppConfig.lastFcmTokenKey);
    await _storage.delete(key: AppConfig.lastVoipTokenKey);
    // Belt-and-suspenders: wipe any leftover FlutterSecureStorage entries
    // so a DB reset cannot leave a "ghost" logged-in session on device.
    try {
      await _storage.deleteAll();
    } catch (_) {
      // Some platforms restrict deleteAll; keyed deletes above still apply.
    }
    await IncomingCallAndroid.clearSession();
  }

  String _newDeviceId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
