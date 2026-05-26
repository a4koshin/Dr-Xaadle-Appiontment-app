import 'package:get/get.dart';
import 'package:dio/dio.dart';
import '../data/repositories/authRepository.dart';
import '../data/models/userModel.dart';
import '../core/storage/appStorage.dart';
import '../app/routes/appRoutes.dart';
import '../core/network/apiClient.dart';
import '../core/network/socketClient.dart';

class AuthController extends GetxController {
  final AuthRepository _repository = AuthRepository();

  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final user = Rxn<UserModel>();

  @override
  void onInit() {
    super.onInit();
    checkAuth();
  }

  Future<void> checkAuth() async {
    final isLoggedIn = await AppStorage.isLoggedIn();
    if (isLoggedIn) {
      final isDoctor = await AppStorage.isDoctor();
      if (isDoctor) {
        Get.offAllNamed(AppRoutes.doctorHome);
      } else {
        Get.offAllNamed(AppRoutes.patientHome);
      }
    } else {
      Get.offAllNamed(AppRoutes.login);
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

  Future<void> logout() async {
    try {
      await _repository.logout();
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
      Get.snackbar(
        'Success',
        'Reset code sent to your email.',
        snackPosition: SnackPosition.BOTTOM,
      );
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
