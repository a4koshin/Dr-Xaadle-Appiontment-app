import 'package:flutter/material.dart';

import '../models/doctor_service_model.dart';
import '../models/doctor_patient_list_item.dart';
import '../models/user_model.dart';
import '../services/doctor_service.dart';
import 'provider_error_helper.dart';

/// Holds doctor profile, slots, and services.
class DoctorProvider extends ChangeNotifier {
  DoctorProvider({required this.doctorService});

  final DoctorService doctorService;

  UserModel? doctorUser;
  Map<String, dynamic>? availableSlots;
  List<DoctorServiceModel> services = [];
  List<DoctorPatientListItem> patients = [];
  bool isLoading = false;
  bool isLoadingPatients = false;
  String? errorMessage;
  String? patientsErrorMessage;

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> loadProfile() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      doctorUser = await doctorService.getProfile();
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

  Future<bool> loadPatients() async {
    isLoadingPatients = true;
    patientsErrorMessage = null;
    notifyListeners();

    try {
      patients = await doctorService.getPatients();
      isLoadingPatients = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoadingPatients = false;
      patientsErrorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> loadSlots(String date) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      availableSlots = await doctorService.getAvailableSlots(date);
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

  Future<bool> loadServices() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      services = await doctorService.getServices();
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

  Future<bool> updateAvailability(List<Map<String, dynamic>> slots) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await doctorService.updateAvailability(slots);
      doctorUser = await doctorService.getProfile();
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

  Future<bool> updateProfile(Map<String, dynamic> body) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await doctorService.updateProfile(body);
      doctorUser = await doctorService.getProfile();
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

  Future<bool> toggleAcceptingStatus(bool isAccepting) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await doctorService.updateAcceptingStatus(isAccepting);
      doctorUser = await doctorService.getProfile();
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

  Future<bool> createService({
    required String title,
    required int durationMin,
    String? description,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await doctorService.createService(
        title: title,
        durationMin: durationMin,
        description: description,
      );
      services = await doctorService.getServices();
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

  Future<bool> updateService(
    String serviceId,
    Map<String, dynamic> body,
  ) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await doctorService.updateService(serviceId, body);
      services = await doctorService.getServices();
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

  Future<bool> deleteService(String serviceId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await doctorService.deleteService(serviceId);
      services = await doctorService.getServices();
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
