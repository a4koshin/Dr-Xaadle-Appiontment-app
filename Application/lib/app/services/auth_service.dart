import 'package:dio/dio.dart';

import '../models/google_oauth_config.dart';
import '../models/user_model.dart';
import 'api_client.dart';
import 'api_response_parser.dart';
import 'token_storage_service.dart';

/// Result of verifying a phone OTP during registration.
class PhoneRegisterVerification {
  const PhoneRegisterVerification({
    required this.phone,
    required this.phoneVerificationToken,
  });

  final String phone;
  final String phoneVerificationToken;
}

/// Auth API calls: phone OTP, register, logout, me, forgot/reset password, Google.
class AuthService {
  AuthService({required this._apiClient, required this._tokenStorage});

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

  Future<String> sendPhoneOtp({
    required String phone,
    required String purpose,
  }) async {
    final response = await _apiClient.dio.post(
      '/auth/phone/send-otp',
      data: {'phone': phone, 'purpose': purpose},
    );
    return ApiResponseParser.readMessage(response.data);
  }

  Future<UserModel> verifyPhoneOtpForLogin({
    required String phone,
    required String code,
  }) async {
    final response = await _apiClient.dio.post(
      '/auth/phone/verify-otp',
      data: {'phone': phone, 'code': code, 'purpose': 'login'},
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

  Future<PhoneRegisterVerification> verifyPhoneOtpForRegister({
    required String phone,
    required String code,
  }) async {
    final response = await _apiClient.dio.post(
      '/auth/phone/verify-otp',
      data: {'phone': phone, 'code': code, 'purpose': 'register'},
    );

    final data = ApiResponseParser.readMap(response.data);
    return PhoneRegisterVerification(
      phone: data['phone'] as String,
      phoneVerificationToken: data['phoneVerificationToken'] as String,
    );
  }

  Future<UserModel> register({
    required String phoneVerificationToken,
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.dio.post(
      '/auth/register',
      data: {
        'phoneVerificationToken': phoneVerificationToken,
        'fullName': fullName,
        'email': email,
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
    final fcmToken = await _tokenStorage.getLastFcmToken();
    final deviceId = await _tokenStorage.getDeviceId();

    try {
      await _apiClient.dio.post(
        '/auth/logout',
        data: {
          'refreshToken': ?refreshToken,
          'logoutAll': logoutAll,
          'fcmToken': ?fcmToken,
          'deviceId': ?deviceId,
        },
      );
    } on DioException {
      // Still clear local session if server logout fails.
    }

    await _tokenStorage.clearSession();
  }

  Future<void> deleteAccount({String? password}) async {
    try {
      final response = await _apiClient.dio.delete(
        '/auth/me',
        data: {
          'confirm': true,
          if (password != null && password.isNotEmpty) 'password': password,
        },
      );
      ApiResponseParser.readMessage(response.data);
    } on DioException {
      rethrow;
    }

    await _tokenStorage.clearSession();
  }

  Future<UserModel> getMe() async {
    final response = await _apiClient.dio.get('/auth/me');
    final data = ApiResponseParser.readMap(response.data);
    final user = UserModel.fromJson(data);
    final accessToken = await _tokenStorage.getAccessToken();
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (accessToken != null &&
        accessToken.isNotEmpty &&
        refreshToken != null &&
        refreshToken.isNotEmpty) {
      await _tokenStorage.saveSession(
        accessToken: accessToken,
        refreshToken: refreshToken,
        userId: user.id,
        role: user.role.value,
      );
    }
    return user;
  }

  Future<UserModel> updateProfile({
    required String fullName,
    required String phone,
    String? email,
    String? avatarUrl,
  }) async {
    final body = <String, dynamic>{
      'fullName': fullName,
      'phone': phone,
      'email': email?.trim() ?? '',
    };

    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      body['avatarUrl'] = avatarUrl;
    }

    final response = await _apiClient.dio.patch('/auth/me', data: body);
    final data = ApiResponseParser.readMap(response.data);
    return UserModel.fromJson(data);
  }

  Future<String> forgotPassword({required String email}) async {
    final response = await _apiClient.dio.post(
      '/auth/forgot-password',
      data: {'email': email},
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
      data: {'email': email, 'code': code, 'newPassword': newPassword},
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
      data: {'idToken': idToken},
    );

    final data = ApiResponseParser.readMap(response.data);
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

    final accessToken =
        data['accessToken'] as String? ?? data['token'] as String;
    final refreshToken = data['refreshToken'] as String;

    await _tokenStorage.saveSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: user.id,
      role: user.role.value,
    );

    return user;
  }

  Future<void> updateFcmToken(
    String fcmToken, {
    String platform = 'android',
  }) async {
    final deviceId = await _tokenStorage.getOrCreateDeviceId();
    await _tokenStorage.saveLastFcmToken(fcmToken);
    await _apiClient.dio.patch(
      '/auth/fcm-token',
      data: {'fcmToken': fcmToken, 'platform': platform, 'deviceId': deviceId},
    );
  }

  Future<void> unregisterFcmToken() async {
    final fcmToken = await _tokenStorage.getLastFcmToken();
    final deviceId = await _tokenStorage.getDeviceId();
    if (fcmToken == null && deviceId == null) {
      return;
    }
    try {
      await _apiClient.dio.delete(
        '/auth/fcm-token',
        data: {
          'fcmToken': ?fcmToken,
          'deviceId': ?deviceId,
        },
      );
    } on DioException {
      // Logout still proceeds if unregister fails.
    }
  }

  Future<void> updateVoipToken(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final last = await _tokenStorage.getLastVoipToken();
    if (last == trimmed) {
      return;
    }
    final deviceId = await _tokenStorage.getOrCreateDeviceId();
    await _apiClient.dio.patch(
      '/auth/voip-token',
      data: {'token': trimmed, 'deviceId': deviceId},
    );
    await _tokenStorage.saveLastVoipToken(trimmed);
  }

  Future<void> unregisterVoipToken() async {
    final voipToken = await _tokenStorage.getLastVoipToken();
    final deviceId = await _tokenStorage.getDeviceId();
    if (voipToken == null && deviceId == null) {
      return;
    }
    try {
      await _apiClient.dio.delete(
        '/auth/voip-token',
        data: {
          'token': ?voipToken,
          'deviceId': ?deviceId,
        },
      );
    } on DioException {
      // Logout still proceeds if unregister fails.
    }
    await _tokenStorage.clearLastVoipToken();
  }
}
