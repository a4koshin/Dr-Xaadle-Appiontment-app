import '../../core/network/apiClient.dart';
import '../../core/network/apiEndpoints.dart';
import '../../core/storage/appStorage.dart';

class AuthRepository {
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String phone,
    String? email,
    required String password,
  }) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.register,
      data: {
        'fullName': fullName,
        'phone': phone,
        if (email != null) 'email': email,
        'password': password,
      },
    );
    return response.data;
  }

  Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  }) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.login,
      data: {'phone': phone, 'password': password},
    );
    return response.data;
  }

  Future<String?> fetchGoogleWebClientId() async {
    final response = await ApiClient.dio.get(ApiEndpoints.googleConfig);
    final data = response.data['data'];
    if (data is Map && data['webClientId'] != null) {
      final id = data['webClientId'].toString().trim();
      return id.isEmpty ? null : id;
    }
    return null;
  }

  Future<Map<String, dynamic>> googleLogin(String idToken) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.googleAuth,
      data: {'idToken': idToken},
    );
    return response.data;
  }

  Future<Map<String, dynamic>> getMe() async {
    final response = await ApiClient.dio.get(ApiEndpoints.me);
    return response.data;
  }

  Future<Map<String, dynamic>> updateProfile({
    required String fullName,
    required String phone,
    String? email,
  }) async {
    final response = await ApiClient.dio.patch(
      ApiEndpoints.updateProfile,
      data: {
        'fullName': fullName,
        'phone': phone,
        'email': email ?? '',
      },
    );
    return response.data;
  }

  Future<void> logout({bool logoutAll = false}) async {
    final refreshToken = await AppStorage.getRefreshToken();
    await ApiClient.dio.post(
      ApiEndpoints.logout,
      data: {
        if (refreshToken != null) 'refreshToken': refreshToken,
        'logoutAll': logoutAll,
      },
    );
  }

  Future<void> updateFcmToken(String token) async {
    await ApiClient.dio.patch(ApiEndpoints.fcmToken, data: {'fcmToken': token});
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.forgotPassword,
      data: {'email': email},
    );
    return response.data;
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final response = await ApiClient.dio.post(
      ApiEndpoints.resetPassword,
      data: {'email': email, 'code': code, 'newPassword': newPassword},
    );
    return response.data;
  }
}
