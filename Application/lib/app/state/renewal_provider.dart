import 'package:flutter/material.dart';

import '../models/renewal_request_model.dart';
import '../services/renewal_service.dart';
import 'provider_error_helper.dart';

/// Holds prescription renewal requests for both patient and doctor views.
class RenewalProvider extends ChangeNotifier {
  RenewalProvider({required this.renewalService});

  final RenewalService renewalService;

  List<RenewalRequestModel> myRequests = [];
  List<RenewalRequestModel> pendingRequests = [];

  bool isLoading = false;
  bool isSubmitting = false;
  String? errorMessage;

  bool hasPendingRequestFor(String prescriptionId) {
    return myRequests.any(
      (request) =>
          request.sourcePrescriptionId == prescriptionId &&
          request.status == RenewalStatus.pending,
    );
  }

  Future<bool> loadMyRequests() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      myRequests = await renewalService.getMyRenewals();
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

  Future<bool> loadPendingRequests() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      pendingRequests = await renewalService.getPendingRenewals();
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

  Future<bool> submitRenewal({
    required String prescriptionId,
    String? patientNote,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      final request = await renewalService.createRenewal(
        prescriptionId: prescriptionId,
        patientNote: patientNote,
      );
      myRequests.insert(0, request);
      isSubmitting = false;
      notifyListeners();
      return true;
    } catch (error) {
      isSubmitting = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> approveRequest(String requestId, {String? doctorNote}) async {
    return _respond(
      () => renewalService.approveRenewal(requestId, doctorNote: doctorNote),
      requestId,
    );
  }

  Future<bool> declineRequest(String requestId, {String? doctorNote}) async {
    return _respond(
      () => renewalService.declineRenewal(requestId, doctorNote: doctorNote),
      requestId,
    );
  }

  Future<bool> _respond(
    Future<RenewalRequestModel> Function() action,
    String requestId,
  ) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await action();
      pendingRequests.removeWhere((request) => request.id == requestId);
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
