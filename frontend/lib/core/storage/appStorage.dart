import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppStorage {
  static const _storage = FlutterSecureStorage();

  // Keys
  static const String _tokenKey = 'token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';
  static const String _userRoleKey = 'user_role';
  static const String _userNameKey = 'user_name';
  static const String _userPhoneKey = 'user_phone';
  static const String _userEmailKey = 'user_email';

  // Access token
  static Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<String?> getToken() async {
    return _storage.read(key: _tokenKey);
  }

  static Future<void> removeToken() async {
    await _storage.delete(key: _tokenKey);
  }

  // Refresh token
  static Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _refreshTokenKey, value: token);
  }

  static Future<String?> getRefreshToken() async {
    return _storage.read(key: _refreshTokenKey);
  }

  // User
  static Future<void> saveUser({
    required String id,
    required String role,
    required String fullName,
    required String phone,
    String? email,
  }) async {
    await _storage.write(key: _userIdKey, value: id);
    await _storage.write(key: _userRoleKey, value: role);
    await _storage.write(key: _userNameKey, value: fullName);
    await _storage.write(key: _userPhoneKey, value: phone);
    if (email != null && email.isNotEmpty) {
      await _storage.write(key: _userEmailKey, value: email);
    } else {
      await _storage.delete(key: _userEmailKey);
    }
  }

  static Future<String?> getUserId() async {
    return _storage.read(key: _userIdKey);
  }

  static Future<String?> getUserRole() async {
    return _storage.read(key: _userRoleKey);
  }

  static Future<String?> getUserName() async {
    return _storage.read(key: _userNameKey);
  }

  static Future<String?> getUserPhone() async {
    return _storage.read(key: _userPhoneKey);
  }

  static Future<String?> getUserEmail() async {
    return _storage.read(key: _userEmailKey);
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null;
  }

  static Future<bool> isDoctor() async {
    final role = await getUserRole();
    return role == 'DOCTOR';
  }

  // Clear all — logout
  static Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
