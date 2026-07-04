import 'package:flutter/material.dart';

import '../services/payment_preferences_service.dart';
import 'provider_error_helper.dart';

/// Holds saved payment preferences for the patient.
class PaymentPreferencesProvider extends ChangeNotifier {
  PaymentPreferencesProvider({required this.paymentPreferencesService});

  final PaymentPreferencesService paymentPreferencesService;

  String? evcPlusPhone;
  bool isLoading = false;
  String? errorMessage;

  Future<bool> loadPreferences({
    required String userId,
    String? fallbackPhone,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      evcPlusPhone = await paymentPreferencesService.getEvcPlusPhone(userId);
      if ((evcPlusPhone == null || evcPlusPhone!.isEmpty) &&
          fallbackPhone != null &&
          fallbackPhone.isNotEmpty) {
        evcPlusPhone = fallbackPhone;
      }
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

  Future<bool> saveEvcPlusPhone(String userId, String phone) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await paymentPreferencesService.saveEvcPlusPhone(userId, phone);
      evcPlusPhone = phone;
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
