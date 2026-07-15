import 'package:flutter/material.dart';

import '../models/health_profile_model.dart';
import '../services/health_profile_service.dart';
import 'provider_error_helper.dart';

/// Holds the logged-in patient's health profile.
class HealthProfileProvider extends ChangeNotifier {
  HealthProfileProvider({required this.healthProfileService});

  final HealthProfileService healthProfileService;

  HealthProfileModel? healthProfile;
  HealthProfileModel? viewedPatientProfile;
  String? viewedPatientId;
  bool isLoading = false;
  bool isLoadingPatientProfile = false;
  String? errorMessage;

  Future<bool> loadMyProfile() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      healthProfile = await healthProfileService.getMyProfile();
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

  Future<bool> loadPatientProfile(String patientId) async {
    isLoadingPatientProfile = true;
    errorMessage = null;
    notifyListeners();

    try {
      viewedPatientProfile =
          await healthProfileService.getPatientProfile(patientId);
      viewedPatientId = patientId;
      isLoadingPatientProfile = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoadingPatientProfile = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  void clearViewedPatientProfile() {
    viewedPatientProfile = null;
    viewedPatientId = null;
  }

  Future<bool> savePersonalDetails({
    required int? age,
    String? gender,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final existing = healthProfile;
      healthProfile = await healthProfileService.upsertMyProfile(
        age: age,
        gender: gender ?? existing?.gender,
        bloodType: existing?.bloodType,
        weight: existing?.weight,
        height: existing?.height,
        allergies: existing?.allergies,
        chronicConditions: existing?.chronicConditions,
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

  Future<bool> saveMedicalDetails({
    String? bloodType,
    String? weight,
    String? height,
    String? allergies,
    String? chronicConditions,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final existing = healthProfile;
      healthProfile = await healthProfileService.upsertMyProfile(
        age: existing?.age,
        bloodType: _emptyToNull(bloodType),
        weight: _emptyToNull(weight),
        height: _emptyToNull(height),
        allergies: _emptyToNull(allergies),
        chronicConditions: _emptyToNull(chronicConditions),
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

  String? _emptyToNull(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return value.trim();
  }
}
