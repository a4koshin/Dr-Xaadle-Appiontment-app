import 'package:flutter/material.dart';

import '../models/waitlist_entry_model.dart';
import '../services/waitlist_service.dart';
import 'provider_error_helper.dart';

/// Holds the patient's slot-waitlist state.
class WaitlistProvider extends ChangeNotifier {
  WaitlistProvider({required this.waitlistService});

  final WaitlistService waitlistService;

  List<WaitlistEntryModel> myWaitlist = [];
  bool isOnWaitlistForSelectedDate = false;
  bool isSubmitting = false;
  bool isLoading = false;
  String? errorMessage;

  Future<bool> checkStatus(String date) async {
    try {
      isOnWaitlistForSelectedDate = await waitlistService.getStatus(date);
      notifyListeners();
      return isOnWaitlistForSelectedDate;
    } catch (_) {
      return false;
    }
  }

  Future<bool> join({required String date, String? notes}) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await waitlistService.join(date: date, notes: notes);
      isOnWaitlistForSelectedDate = true;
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

  Future<bool> leave(String date) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await waitlistService.leave(date);
      isOnWaitlistForSelectedDate = false;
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

  Future<bool> loadMyWaitlist() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      myWaitlist = await waitlistService.getMyWaitlist();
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
