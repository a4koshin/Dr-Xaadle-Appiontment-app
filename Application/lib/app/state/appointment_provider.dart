import 'package:flutter/material.dart';

import '../models/appointment_model.dart';
import '../models/appointment_patient_model.dart';
import '../services/appointment_service.dart';
import 'provider_error_helper.dart';

/// Holds appointment list, current appointment, and booking draft data.
class AppointmentProvider extends ChangeNotifier {
  AppointmentProvider({required this.appointmentService});

  final AppointmentService appointmentService;

  List<AppointmentModel> appointments = [];
  List<AppointmentModel> pendingAppointments = [];
  List<AppointmentModel> allAppointments = [];
  AppointmentModel? currentAppointment;

  String? bookingScheduledAt;
  String? bookingSymptoms;
  int bookingSeverity = 1;
  String? bookingDuration;
  String? bookingNotes;

  bool isLoading = false;
  String? errorMessage;

  void clearError() {
    if (errorMessage == null) {
      return;
    }
    errorMessage = null;
    notifyListeners();
  }

  /// Drops in-memory appointment lists (e.g. after a DB wipe / re-login).
  void clearLocalState() {
    appointments = [];
    pendingAppointments = [];
    allAppointments = [];
    currentAppointment = null;
    errorMessage = null;
    isLoading = false;
    notifyListeners();
  }

  void _removeFromLists(String appointmentId) {
    appointments = [
      for (final appointment in appointments)
        if (appointment.id != appointmentId) appointment,
    ];
    pendingAppointments = [
      for (final appointment in pendingAppointments)
        if (appointment.id != appointmentId) appointment,
    ];
    allAppointments = [
      for (final appointment in allAppointments)
        if (appointment.id != appointmentId) appointment,
    ];
    if (currentAppointment?.id == appointmentId) {
      currentAppointment = null;
    }
  }

  void setBookingDraft({
    String? scheduledAt,
    String? symptoms,
    int? severity,
    String? duration,
    String? notes,
  }) {
    if (scheduledAt != null) {
      bookingScheduledAt = scheduledAt;
    }
    if (symptoms != null) {
      bookingSymptoms = symptoms;
    }
    if (severity != null) {
      bookingSeverity = severity;
    }
    if (duration != null) {
      bookingDuration = duration;
    }
    if (notes != null) {
      bookingNotes = notes;
    }
    notifyListeners();
  }

  void clearBookingDraft() {
    bookingScheduledAt = null;
    bookingSymptoms = null;
    bookingSeverity = 1;
    bookingDuration = null;
    bookingNotes = null;
    notifyListeners();
  }

  void selectAppointment(AppointmentModel appointment) {
    currentAppointment = appointment;
    notifyListeners();
  }

  Future<bool> loadMyAppointments() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      appointments = await appointmentService.getMyAppointments();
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

  Future<bool> loadPendingAppointments() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      pendingAppointments = await appointmentService.getPendingAppointments();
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

  Future<bool> loadAllAppointments() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      allAppointments = await appointmentService.getAllAppointments();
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

  AppointmentModel? _cachedAppointment(String appointmentId) {
    for (final appointment in appointments) {
      if (appointment.id == appointmentId) {
        return appointment;
      }
    }
    return null;
  }

  Future<bool> loadAppointmentById(String appointmentId) async {
    isLoading = true;
    errorMessage = null;

    final cached = _cachedAppointment(appointmentId);
    if (cached != null) {
      currentAppointment = cached;
    }
    notifyListeners();

    try {
      currentAppointment = await appointmentService.getAppointmentById(
        appointmentId,
      );
      _replaceInList(currentAppointment!);
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      final raw = getProviderErrorRaw(error).toLowerCase();
      final missing =
          raw.contains('not found') ||
          raw.contains('access denied') ||
          raw.contains('no longer');

      // Never keep a wiped/missing appointment as a successful cache hit.
      if (missing) {
        _removeFromLists(appointmentId);
        isLoading = false;
        errorMessage = getProviderErrorMessage(error);
        notifyListeners();
        return false;
      }

      try {
        appointments = await appointmentService.getMyAppointments();
        final fromList = _cachedAppointment(appointmentId);
        if (fromList != null) {
          currentAppointment = fromList;
          isLoading = false;
          notifyListeners();
          return true;
        }
        if (currentAppointment?.id == appointmentId) {
          currentAppointment = null;
        }
      } catch (_) {
        // Fall through to the original error message.
      }

      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> bookAppointment() async {
    if (bookingScheduledAt == null ||
        bookingSymptoms == null ||
        bookingDuration == null) {
      errorMessage = 'Please complete the booking form.';
      notifyListeners();
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final appointment = await appointmentService.bookAppointment(
        scheduledAt: bookingScheduledAt!,
        symptoms: bookingSymptoms!,
        severity: bookingSeverity,
        duration: bookingDuration!,
        notes: bookingNotes,
      );

      currentAppointment = appointment;
      appointments.insert(0, appointment);
      clearBookingDraft();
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

  Future<bool> approveAppointment(String appointmentId) async {
    return _updateAppointment(
      () => appointmentService.approveAppointment(appointmentId),
    );
  }

  Future<bool> declineAppointment(String appointmentId) async {
    return _updateAppointment(
      () => appointmentService.declineAppointment(appointmentId),
    );
  }

  Future<bool> cancelAppointment(String appointmentId, {String? reason}) async {
    return _updateAppointment(
      () => appointmentService.cancelAppointment(appointmentId, reason: reason),
    );
  }

  Future<bool> completeAppointment(String appointmentId) async {
    return _updateAppointment(
      () => appointmentService.completeAppointment(appointmentId),
    );
  }

  Future<bool> rescheduleAppointment({
    required String appointmentId,
    required String scheduledAt,
  }) async {
    return _updateAppointment(
      () => appointmentService.rescheduleAppointment(
        appointmentId: appointmentId,
        scheduledAt: scheduledAt,
      ),
    );
  }

  Future<bool> _updateAppointment(
    Future<AppointmentModel> Function() action,
  ) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final updated = await action();
      currentAppointment = _mergePatient(currentAppointment, updated);
      _replaceInList(currentAppointment!);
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

  void _replaceInList(AppointmentModel updated) {
    for (int i = 0; i < appointments.length; i++) {
      if (appointments[i].id == updated.id) {
        appointments[i] = _mergePatient(appointments[i], updated);
        return;
      }
    }
    appointments.insert(0, updated);
  }

  AppointmentModel _mergePatient(
    AppointmentModel? previous,
    AppointmentModel next,
  ) {
    final previousPatient = previous?.patient;
    final nextPatient = next.patient;
    if (previousPatient == null || nextPatient == null) {
      return next;
    }
    if (nextPatient.avatarUrl != null && nextPatient.avatarUrl!.isNotEmpty) {
      return next;
    }
    if (previousPatient.avatarUrl == null ||
        previousPatient.avatarUrl!.isEmpty) {
      return next;
    }
    return AppointmentModel(
      id: next.id,
      patientId: next.patientId,
      scheduledAt: next.scheduledAt,
      slotDuration: next.slotDuration,
      status: next.status,
      symptoms: next.symptoms,
      severity: next.severity,
      duration: next.duration,
      agoraChannel: next.agoraChannel,
      notes: next.notes,
      reminded1h: next.reminded1h,
      reminded15m: next.reminded15m,
      createdAt: next.createdAt,
      updatedAt: next.updatedAt,
      patient: AppointmentPatientModel(
        id: nextPatient.id,
        fullName: nextPatient.fullName,
        phone: nextPatient.phone ?? previousPatient.phone,
        fcmToken: nextPatient.fcmToken ?? previousPatient.fcmToken,
        avatarUrl: previousPatient.avatarUrl,
        age: nextPatient.age ?? previousPatient.age,
      ),
      payment: next.payment ?? previous?.payment,
      prescription: next.prescription ?? previous?.prescription,
      reviewId: next.reviewId ?? previous?.reviewId,
      cancellationReason: next.cancellationReason,
    );
  }
}
