import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../models/enums/user_role.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/google_sign_in_service.dart';
import 'provider_error_helper.dart';

/// Holds current user and login state.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this.authService,
    required this.googleSignInService,
  });

  final AuthService authService;
  final GoogleSignInService googleSignInService;

  UserModel? currentUser;
  bool isLoading = false;
  bool isGoogleLoading = false;
  String? errorMessage;

  bool get isLoggedIn {
    return currentUser != null;
  }

  UserRole? get userRole {
    return currentUser?.role;
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> sendPhoneOtp({
    required String phone,
    required String purpose,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await authService.sendPhoneOtp(phone: phone, purpose: purpose);
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> verifyPhoneOtpForLogin({
    required String phone,
    required String code,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      currentUser = await authService.verifyPhoneOtpForLogin(
        phone: phone,
        code: code,
      );
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<PhoneRegisterVerification?> verifyPhoneOtpForRegister({
    required String phone,
    required String code,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final result = await authService.verifyPhoneOtpForRegister(
        phone: phone,
        code: code,
      );
      isLoading = false;
      notifyListeners();
      return result;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return null;
    }
  }

  Future<bool> register({
    required String phoneVerificationToken,
    required String fullName,
    required String email,
    required String password,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      currentUser = await authService.register(
        phoneVerificationToken: phoneVerificationToken,
        fullName: fullName,
        email: email,
        password: password,
      );
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    isGoogleLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final config = await authService.fetchGoogleConfig();
      final webClientId =
          AppConfig.googleWebClientId ?? config.webClientId;
      final iosClientId =
          AppConfig.googleIosClientId ?? config.iosClientId;

      if (webClientId == null || webClientId.isEmpty) {
        isGoogleLoading = false;
        errorMessage = 'Google sign-in is not configured on the server.';
        notifyListeners();
        return false;
      }

      await googleSignInService.configure(
        webClientId: webClientId,
        iosClientId: iosClientId,
      );
      final idToken = await googleSignInService.signInAndGetIdToken();

      if (idToken == null) {
        isGoogleLoading = false;
        notifyListeners();
        return false;
      }

      currentUser = await authService.googleAuth(idToken: idToken);
      isGoogleLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isGoogleLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> loadCurrentUser() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final hasToken = await authService.hasValidToken();
      if (!hasToken) {
        currentUser = null;
        isLoading = false;
        notifyListeners();
        return false;
      }

      currentUser = await authService.getMe();
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      // DB wipe / deleted user: drop local tokens so screens stop showing ghosts.
      await authService.clearSession();
      isLoading = false;
      currentUser = null;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<void> refreshCurrentUser() async {
    try {
      currentUser = await authService.getMe();
      notifyListeners();
    } catch (_) {
      // Auth is gone (e.g. wiped DB) — clear session instead of keeping a ghost user.
      await authService.clearSession();
      if (currentUser != null) {
        currentUser = null;
        notifyListeners();
      }
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String phone,
    String? email,
    String? avatarUrl,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final updated = await authService.updateProfile(
        fullName: fullName,
        phone: phone,
        email: email,
        avatarUrl: avatarUrl,
      );
      final previous = currentUser;
      currentUser = UserModel(
        id: updated.id,
        fullName: updated.fullName,
        phone: updated.phone,
        role: updated.role,
        email: updated.email,
        fcmToken: previous?.fcmToken,
        avatarUrl: updated.avatarUrl ?? previous?.avatarUrl,
        createdAt: updated.createdAt ?? previous?.createdAt,
        updatedAt: updated.updatedAt,
        doctorProfile: previous?.doctorProfile,
      );
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> logout({bool logoutAll = false}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await authService.logout(logoutAll: logoutAll);
      currentUser = null;
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAccount({String? password}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await authService.deleteAccount(password: password);
      currentUser = null;
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> forgotPassword({required String email}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await authService.forgotPassword(email: email);
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await authService.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
      );
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }
}
