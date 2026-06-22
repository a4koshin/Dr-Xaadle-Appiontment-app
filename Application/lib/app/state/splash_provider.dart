import 'package:flutter/material.dart';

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

    if (hasToken) {
      final role = await authService.getStoredRole();
      if (role == 'DOCTOR') {
        destination = SplashDestination.doctorHome;
      } else {
        destination = SplashDestination.patientHome;
      }
    } else {
      destination = SplashDestination.login;
    }

    isLoading = false;
    notifyListeners();
  }
}
