import 'package:flutter/material.dart';

import '../models/enums/user_role.dart';
import '../services/auth_service.dart';

/// Where the splash screen should go after startup.
enum SplashDestination {
  login,
  patientHome,
  doctorHome,
  placeholder,
}

/// Holds splash state. Calls [AuthService], not the API directly from UI.
class SplashProvider extends ChangeNotifier {
  SplashProvider({required this.authService});

  final AuthService authService;

  bool isLoading = true;
  SplashDestination? destination;

  Future<void> startSplash() async {
    isLoading = true;
    destination = null;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 2200));

    final hasToken = await authService.hasValidToken();
    if (!hasToken) {
      destination = SplashDestination.login;
      isLoading = false;
      notifyListeners();
      return;
    }

    // Token in secure storage is not enough after a DB wipe — prove it with /auth/me.
    try {
      final user = await authService.getMe();
      destination = user.role == UserRole.doctor
          ? SplashDestination.doctorHome
          : SplashDestination.patientHome;
    } catch (_) {
      await authService.clearSession();
      destination = SplashDestination.login;
    }

    isLoading = false;
    notifyListeners();
  }
}
