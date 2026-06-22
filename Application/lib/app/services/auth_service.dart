import 'package:dio/dio.dart';

import '../models/google_oauth_config.dart';
import '../models/user_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';
import 'token_storage_service.dart';

/// Auth API calls: register, login, logout, me, forgot/reset password.
class AuthService {
  AuthService({
    required ApiClient apiClient,
    required TokenStorageService tokenStorage,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage;

  final ApiClient _apiClient;
  final TokenStorageService _tokenStorage;

  Future<bool> hasValidToken() {
    return _tokenStorage.hasAccessToken();
  }

  Future<String?> getStoredRole() {
    return _tokenStorage.getUserRole();
  }

  Future<String?> getAccessToken() {
    return _tokenStorage.getAccessToken();
  }

  Future<void> clearSession() {
    return _tokenStorage.clearSession();
  }

  Future<UserModel> register({
    required String fullName,
    required String phone,
    required String password,
    String? email,
  }) async {
    final body = <String, dynamic>{
      'fullName': fullName,
      'phone': phone,
      'password': password,
    };

    if (email != null && email.isNotEmpty) {
      body['email'] = email;
    }

    final response = await _apiClient.dio.post('/auth/register', data: body);
    final data = ApiResponseParser.readMap(response.data);

    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    final accessToken = data['accessToken'] as String;
    final refreshToken = data['refreshToken'] as String;

    await _tokenStorage.saveSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: user.id,
      role: user.role.value,
    );

    return user;
  }

  Future<UserModel> login({
    required String phone,
    required String password,
  }) async {
    final response = await _apiClient.dio.post(
      '/auth/login',
      data: {
        'phone': phone,
        'password': password,
      },
    );

    final data = ApiResponseParser.readMap(response.data);
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    final accessToken = data['accessToken'] as String;
    final refreshToken = data['refreshToken'] as String;

    await _tokenStorage.saveSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: user.id,
      role: user.role.value,
    );

    return user;
  }

  Future<void> logout({bool logoutAll = false}) async {
    final refreshToken = await _tokenStorage.getRefreshToken();

    try {
      await _apiClient.dio.post(
        '/auth/logout',
        data: {
          if (refreshToken != null) 'refreshToken': refreshToken,
          'logoutAll': logoutAll,
        },
      );
    } on DioException {
      // Still clear local session if server logout fails.
    }

    await _tokenStorage.clearSession();
  }

  Future<UserModel> getMe() async {
    final response = await _apiClient.dio.get('/auth/me');
    final data = ApiResponseParser.readMap(response.data);
    return UserModel.fromJson(data);
  }

  Future<String> forgotPassword({required String email}) async {
    final response = await _apiClient.dio.post(
      '/auth/forgot-password',
      data: {
        'email': email,
      },
    );
    return ApiResponseParser.readMessage(response.data);
  }

  Future<String> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final response = await _apiClient.dio.post(
      '/auth/reset-password',
      data: {
        'email': email,
        'code': code,
        'newPassword': newPassword,
      },
    );
    return ApiResponseParser.readMessage(response.data);
  }

  Future<GoogleOAuthConfig> fetchGoogleConfig() async {
    final response = await _apiClient.dio.get('/auth/google-config');
    final data = ApiResponseParser.readMap(response.data);
    return GoogleOAuthConfig.fromJson(data);
  }

  Future<UserModel> googleAuth({required String idToken}) async {
    final response = await _apiClient.dio.post(
      '/auth/google',
      data: {
        'idToken': idToken,
      },
    );

    final data = ApiResponseParser.readMap(response.data);
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

    final accessToken = data['accessToken'] as String? ?? data['token'] as String;
    final refreshToken = data['refreshToken'] as String;

    await _tokenStorage.saveSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: user.id,
      role: user.role.value,
    );

    return user;
  }
}
