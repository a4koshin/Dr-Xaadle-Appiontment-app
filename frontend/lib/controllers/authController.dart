import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../core/constants/appConstants.dart';
import '../data/repositories/authRepository.dart';
import '../data/models/userModel.dart';
import '../core/storage/appStorage.dart';
import '../app/routes/appRoutes.dart';
import '../core/network/apiClient.dart';
import '../core/network/socketClient.dart';
import '../core/services/pushNotificationService.dart';
import 'navigationController.dart';

class AuthController extends GetxController {
  final AuthRepository _repository = AuthRepository();
  static const _googleScopes = ['email', 'profile'];

  GoogleSignIn get _googleSignIn {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return GoogleSignIn(
        scopes: _googleScopes,
        clientId: AppConstants.googleIosClientId,
      );
    }
    return GoogleSignIn(
      scopes: _googleScopes,
      serverClientId: AppConstants.googleWebClientId,
    );
  }

  final isLoading = false.obs;
  final isUpdatingProfile = false.obs;
  final errorMessage = ''.obs;
  final user = Rxn<UserModel>();

  @override
  void onInit() {
    super.onInit();
    // Splash (or login) calls checkAuth — avoid navigating twice on startup.
  }

  void _resetNavToHome() {
    if (Get.isRegistered<NavigationController>()) {
      Get.find<NavigationController>().resetToHome();
    }
  }

  Future<void> checkAuth() async {
    final token = await AppStorage.getToken();
    final userId = await AppStorage.getUserId();

    if (token == null || userId == null) {
      Get.offAllNamed(AppRoutes.login);
      return;
    }

    // Connect socket immediately for already-logged-in users
    debugPrint('[Auth] checkAuth — connecting socket for $userId');
    SocketClient.instance.connect(userId);

    final results = await Future.wait([
      AppStorage.getUserRole(),
      AppStorage.getUserName(),
      AppStorage.getUserPhone(),
      AppStorage.getUserEmail(),
    ]);

    final role = results[0];
    final name = results[1];
    final phone = results[2];
    final email = results[3];

    if (role != null && name != null) {
      user.value = UserModel(
        id: userId,
        fullName: name,
        phone: phone ?? '',
        role: role,
        email: email,
        createdAt: DateTime.now(),
      );
      await PushNotificationService.syncTokenAfterLogin();
    }

    _resetNavToHome();

    if (role == 'DOCTOR') {
      Get.offAllNamed(AppRoutes.doctorHome);
    } else {
      Get.offAllNamed(AppRoutes.patientHome);
    }
  }

  Future<void> register({
    required String fullName,
    required String phone,
    String? email,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.register(
        fullName: fullName,
        phone: phone,
        email: email,
        password: password,
      );

      final data = res['data'];
      final token = data['accessToken'];
      final refreshToken = data['refreshToken'];
      final userData = UserModel.fromJson(data['user']);

      await AppStorage.saveToken(token);
      await AppStorage.saveRefreshToken(refreshToken);
      await AppStorage.saveUser(
        id: userData.id,
        role: userData.role,
        fullName: userData.fullName,
        phone: userData.phone,
        email: userData.email,
      );

      ApiClient.init();
      user.value = userData;
      SocketClient.instance.connect(userData.id);
      _resetNavToHome();
      await PushNotificationService.syncTokenAfterLogin();

      Get.offAllNamed(AppRoutes.patientHome);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> login({required String phone, required String password}) async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.login(phone: phone, password: password);
      await _handleAuthResponse(res['data']);

      _resetNavToHome();

      final userData = user.value!;
      if (userData.isDoctor) {
        Get.offAllNamed(AppRoutes.doctorHome);
      } else {
        Get.offAllNamed(AppRoutes.patientHome);
      }
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> googleLogin() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      await _googleSignIn.signOut();

      final account = await _googleSignIn.signIn();
      if (account == null) {
        isLoading.value = false;
        return;
      }

      final googleAuth = await account.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null) {
        throw Exception('Could not get Google ID token.');
      }

      final res = await _repository.googleLogin(idToken);
      await _handleAuthResponse(res['data']);

      _resetNavToHome();

      Get.offAllNamed(AppRoutes.patientHome);
    } on PlatformException catch (e) {
      if (e.code != 'sign_in_canceled') {
        errorMessage.value = _parseError(e);
      }
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _handleAuthResponse(Map<String, dynamic> data) async {
    final token = data['token'] as String? ?? data['accessToken'] as String;
    final refreshToken = data['refreshToken'] as String?;
    final userData = UserModel.fromJson(data['user']);

    await AppStorage.saveToken(token);
    if (refreshToken != null) {
      await AppStorage.saveRefreshToken(refreshToken);
    }
    await AppStorage.saveUser(
      id: userData.id,
      role: userData.role,
      fullName: userData.fullName,
      phone: userData.phone,
      email: userData.email,
    );

    ApiClient.init();
    user.value = userData;
    SocketClient.instance.connect(userData.id);
    await PushNotificationService.syncTokenAfterLogin();
  }

  Future<void> logout({bool logoutAll = false}) async {
    try {
      await _repository.logout(logoutAll: logoutAll);
    } catch (_) {}
    SocketClient.instance.disconnect();
    _resetNavToHome();
    await AppStorage.clearAll();
    user.value = null;
    Get.offAllNamed(AppRoutes.login);
  }

  Future<void> getMe() async {
    try {
      final res = await _repository.getMe();
      user.value = UserModel.fromJson(res['data']);
    } catch (e) {
      errorMessage.value = _parseError(e);
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String phone,
    String? email,
  }) async {
    isUpdatingProfile.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.updateProfile(
        fullName: fullName,
        phone: phone,
        email: email,
      );
      final userData = UserModel.fromJson(res['data']);
      user.value = userData;
      await AppStorage.saveUser(
        id: userData.id,
        role: userData.role,
        fullName: userData.fullName,
        phone: userData.phone,
        email: userData.email,
      );
      return true;
    } catch (e) {
      errorMessage.value = _parseError(e);
      return false;
    } finally {
      isUpdatingProfile.value = false;
    }
  }

  Future<void> forgotPassword(String email) async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      await _repository.forgotPassword(email);
      Get.toNamed(AppRoutes.resetPassword, arguments: email);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      await _repository.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
      );
      Get.snackbar(
        'Success',
        'Password reset successfully.',
        snackPosition: SnackPosition.BOTTOM,
      );
      Get.offAllNamed(AppRoutes.login);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  String _parseError(dynamic e) {
    try {
      if (e is DioException) {
        if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          return 'Cannot reach the server at ${AppConstants.baseUrl}. '
              'Make sure the backend is running: cd backend && npm run dev';
        }
        final data = e.response?.data;
        if (data is Map && data['message'] != null) {
          return data['message'].toString();
        }
        return 'Something went wrong.';
      }
      if (e is PlatformException) {
        final msg = '${e.message ?? ''} ${e.details ?? ''}';
        if (msg.contains('ApiException: 10') || e.code == 'sign_in_failed') {
          return 'Google Sign-In is not set up for Android. Add SHA-1 '
              '(39:78:B0:DF:...) in Firebase project dr-xaadle-b980d for '
              'com.kooshin.drxaadle, re-download google-services.json, and '
              'set GOOGLE_WEB_CLIENT_ID in backend/.env.';
        }
        if (e.code == 'sign_in_canceled') {
          return '';
        }
      }
      return e.toString();
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}
