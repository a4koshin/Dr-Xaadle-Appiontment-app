import 'package:flutter/material.dart';

import '../models/appointment_model.dart';
import '../services/home_service.dart';
import 'provider_error_helper.dart';

/// Holds doctor home dashboard data.
class DoctorHomeProvider extends ChangeNotifier {
  DoctorHomeProvider({required this.homeService});

  final HomeService homeService;

  DoctorHomeStats stats = const DoctorHomeStats();
  List<AppointmentModel> todayAppointments = [];

  bool isLoading = false;
  String? errorMessage;

  void clearError() {
    if (errorMessage == null) {
      return;
    }
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> loadHome() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final data = await homeService.getDoctorHome();
      stats = data.stats;
      todayAppointments = data.todayAppointments;
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorRaw(error);
      notifyListeners();
      return false;
    }
  }
}
