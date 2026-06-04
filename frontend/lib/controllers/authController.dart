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

class AuthController extends GetxController {
  final AuthRepository _repository = AuthRepository();
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    clientId: AppConstants.googleIosClientId,
  );

  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final user = Rxn<UserModel>();

  @override
  void onInit() {
    super.onInit();
    // Splash (or login) calls checkAuth — avoid navigating twice on startup.
  }

  Future<void> checkAuth() async {
    final isLoggedIn = await AppStorage.isLoggedIn();
    if (!isLoggedIn) {
      Get.offAllNamed(AppRoutes.login);
      return;
    }

    // Read all fields atomically before any controller can clear storage
    final results = await Future.wait([
      AppStorage.getUserId(),
      AppStorage.getUserRole(),
      AppStorage.getUserName(),
      AppStorage.getUserPhone(),
      AppStorage.getUserEmail(),
    ]);

    final id = results[0];
    final role = results[1];
    final name = results[2];
    final phone = results[3];
    final email = results[4];

    if (id != null && role != null && name != null) {
      user.value = UserModel(
        id: id,
        fullName: name,
        phone: phone ?? '',
        role: role,
        email: email,
        createdAt: DateTime.now(),
      );
      SocketClient.instance.connect(id);
    }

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
  }

  Future<void> logout({bool logoutAll = false}) async {
    try {
      await _repository.logout(logoutAll: logoutAll);
    } catch (_) {}
    SocketClient.instance.disconnect();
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
        return e.response?.data['message'] ?? 'Something went wrong.';
      }
      return e.toString();
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}
