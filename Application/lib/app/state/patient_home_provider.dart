import 'package:flutter/material.dart';

import '../models/appointment_model.dart';
import '../models/prescription_model.dart';
import '../services/home_service.dart';
import 'provider_error_helper.dart';

/// Holds patient home dashboard data.
class PatientHomeProvider extends ChangeNotifier {
  PatientHomeProvider({required this.homeService});

  final HomeService homeService;

  AppointmentModel? upcomingAppointment;
  int? countdownMs;
  PrescriptionModel? lastPrescription;
  int unreadNotificationCount = 0;

  bool isLoading = false;
  String? errorMessage;

  void clearError() {
    if (errorMessage == null) {
      return;
    }
    errorMessage = null;
    notifyListeners();
  }

  void clearLocalState() {
    upcomingAppointment = null;
    countdownMs = null;
    lastPrescription = null;
    unreadNotificationCount = 0;
    errorMessage = null;
    isLoading = false;
    notifyListeners();
  }

  Future<bool> loadHome() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final data = await homeService.getPatientHome();
      upcomingAppointment = data.upcomingAppointment;
      countdownMs = data.countdownMs;
      lastPrescription = data.lastPrescription;
      unreadNotificationCount = data.unreadNotificationCount;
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
