import 'package:flutter/material.dart';

import '../models/notification_preferences_model.dart';
import '../services/notification_preferences_service.dart';
import 'provider_error_helper.dart';

/// Holds the patient's notification channel preferences.
class NotificationPreferencesProvider extends ChangeNotifier {
  NotificationPreferencesProvider({required this.notificationPreferencesService});

  final NotificationPreferencesService notificationPreferencesService;

  NotificationPreferencesModel? preferences;
  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;

  Future<bool> loadPreferences() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      preferences = await notificationPreferencesService.getMyPreferences();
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

  /// Optimistically flips [key] to [value], then persists it. Reverts on failure.
  Future<bool> setPreference(String key, bool value) async {
    final previous = preferences;
    if (previous == null) {
      return false;
    }

    preferences = _applyKey(previous, key, value);
    isSaving = true;
    errorMessage = null;
    notifyListeners();

    try {
      preferences = await notificationPreferencesService.updateMyPreferences({
        key: value,
      });
      isSaving = false;
      notifyListeners();
      return true;
    } catch (error) {
      preferences = previous;
      isSaving = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  NotificationPreferencesModel _applyKey(
    NotificationPreferencesModel current,
    String key,
    bool value,
  ) {
    switch (key) {
      case 'appointmentRemindersSms':
        return current.copyWith(appointmentRemindersSms: value);
      case 'appointmentRemindersPush':
        return current.copyWith(appointmentRemindersPush: value);
      case 'appointmentRemindersEmail':
        return current.copyWith(appointmentRemindersEmail: value);
      case 'prescriptionUpdatesSms':
        return current.copyWith(prescriptionUpdatesSms: value);
      case 'prescriptionUpdatesPush':
        return current.copyWith(prescriptionUpdatesPush: value);
      case 'prescriptionUpdatesEmail':
        return current.copyWith(prescriptionUpdatesEmail: value);
      case 'marketingMessagesSms':
        return current.copyWith(marketingMessagesSms: value);
      case 'marketingMessagesPush':
        return current.copyWith(marketingMessagesPush: value);
      case 'marketingMessagesEmail':
        return current.copyWith(marketingMessagesEmail: value);
      default:
        return current;
    }
  }
}
