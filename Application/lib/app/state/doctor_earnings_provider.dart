import 'package:flutter/material.dart';

import '../models/doctor_earnings_model.dart';
import '../services/home_service.dart';
import 'provider_error_helper.dart';

class DoctorEarningsProvider extends ChangeNotifier {
  DoctorEarningsProvider({required this.homeService});

  final HomeService homeService;

  DoctorEarningsPeriod period = DoctorEarningsPeriod.week;
  DoctorEarningsData? earnings;
  bool isLoading = false;
  String? errorMessage;

  void clearError() {
    if (errorMessage == null) {
      return;
    }
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> loadEarnings([DoctorEarningsPeriod? selectedPeriod]) async {
    if (selectedPeriod != null) {
      period = selectedPeriod;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      earnings = await homeService.getDoctorEarnings(period);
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
