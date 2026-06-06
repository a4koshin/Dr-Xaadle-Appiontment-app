import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../constants/appConstants.dart';
import '../services/pushNotificationService.dart';
import '../../controllers/appointmentController.dart';
import '../../controllers/doctorController.dart';
import '../../controllers/doctorHomeController.dart';
import '../../controllers/homeController.dart';
import '../../app/routes/appRoutes.dart';
import '../../app/theme/appColors.dart';

class SocketClient {
  static final SocketClient instance = SocketClient._();
  SocketClient._();

  IO.Socket? _socket;
  String? _userId;
  bool _handlersRegistered = false;
  final Map<String, List<void Function(dynamic)>> _customHandlers = {};

  bool get isConnected => _socket?.connected ?? false;

  void connect(String userId) {
    _userId = userId;
    debugPrint('[Socket] connect requested for userId=$userId');

    if (_socket != null && _socket!.connected) {
      _joinUserRoom();
      return;
    }

    if (_socket != null && !_socket!.connected) {
      debugPrint('[Socket] reconnecting existing socket');
      _socket!.connect();
      return;
    }

    _socket = IO.io(
      AppConstants.socketUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(10)
          .setReconnectionDelay(1000)
          .build(),
    );

    _registerCoreHandlers();
    _reattachCustomHandlers();
    _socket!.connect();
  }

  void _registerCoreHandlers() {
    if (_handlersRegistered || _socket == null) return;
    _handlersRegistered = true;

    _socket!.onConnect((_) {
      debugPrint('[Socket] connected');
      _joinUserRoom();
      _reattachCustomHandlers();
    });

    _socket!.onReconnect((_) {
      debugPrint('[Socket] reconnected');
      _joinUserRoom();
      _reattachCustomHandlers();
    });

    _socket!.onDisconnect((_) {
      debugPrint('[Socket] disconnected');
    });

    _socket!.onConnectError((err) {
      debugPrint('[Socket] connect error: $err');
    });

    _socket!.on('appointment:new', _onAppointmentNew);
    _socket!.on('appointment:approved', _onAppointmentApproved);
    _socket!.on('appointment:declined', _onAppointmentDeclined);
    _socket!.on('appointment:cancelled', _onAppointmentCancelled);
    _socket!.on('payment:confirmed', _onPaymentConfirmed);
    _socket!.on('prescription:ready', _onPrescriptionReady);
    _socket!.on('availability:updated', _onAvailabilityUpdated);
  }

  void _joinUserRoom() {
    if (_userId != null && _socket != null && _socket!.connected) {
      _socket!.emit('join-user-room', {'userId': _userId});
      debugPrint('[Socket] Emitted join-user-room for $_userId');
    }
  }

  void _reattachCustomHandlers() {
    if (_socket == null) return;
    for (final entry in _customHandlers.entries) {
      for (final handler in entry.value) {
        _socket!.off(entry.key, handler);
        _socket!.on(entry.key, handler);
      }
    }
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _userId = null;
    _handlersRegistered = false;
  }

  void emit(String event, dynamic data) {
    if (_socket == null || !_socket!.connected) {
      debugPrint('[Socket] cannot emit $event — socket not connected');
      return;
    }
    debugPrint('[Socket] emit $event → $data');
    _socket!.emit(event, data);
  }

  void on(String event, void Function(dynamic) handler) {
    final handlers = _customHandlers.putIfAbsent(event, () => []);
    if (!handlers.contains(handler)) {
      handlers.add(handler);
    }
    _socket?.off(event, handler);
    _socket?.on(event, handler);
  }

  void off(String event, [void Function(dynamic)? handler]) {
    if (handler != null) {
      _customHandlers[event]?.remove(handler);
      _socket?.off(event, handler);
      return;
    }
    _customHandlers.remove(event);
    _socket?.off(event);
  }

  void _onAppointmentNew(dynamic data) {
    try {
      if (Get.isRegistered<DoctorHomeController>()) {
        final ctrl = Get.find<DoctorHomeController>();
        ctrl.fetchDashboard();
        ctrl.fetchPendingAppointments();
      }
      final patientName = data['patientName'] ?? 'A patient';
      const title = 'New Appointment';
      final body = 'New appointment from $patientName';
      PushNotificationService.showAlert(title: title, body: body);
      Get.snackbar(
        title,
        body,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.dark,
        colorText: AppColors.white,
        duration: const Duration(seconds: 4),
      );
    } catch (_) {}
  }

  void _onAppointmentApproved(dynamic data) {
    try {
      if (Get.isRegistered<AppointmentController>()) {
        Get.find<AppointmentController>().fetchMyAppointments();
      }
      const title = 'Appointment Approved';
      const body = 'Your appointment has been approved!';
      PushNotificationService.showAlert(title: title, body: body);
      Get.snackbar(
        title,
        body,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.primary,
        colorText: AppColors.white,
        duration: const Duration(seconds: 4),
      );
    } catch (_) {}
  }

  void _onAppointmentDeclined(dynamic data) {
    try {
      if (Get.isRegistered<AppointmentController>()) {
        Get.find<AppointmentController>().fetchMyAppointments();
      }
      String message =
          'Your appointment was declined. We will refund your payment if one was made.';
      if (data is Map) {
        final custom = data['message']?.toString();
        if (custom != null && custom.isNotEmpty) message = custom;
      }
      PushNotificationService.showAlert(
        title: 'Appointment Declined',
        body: message,
      );
      Get.snackbar(
        'Appointment Declined',
        message,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.error,
        colorText: AppColors.white,
        duration: const Duration(seconds: 5),
      );
    } catch (_) {}
  }

  void _onAppointmentCancelled(dynamic data) {
    try {
      if (Get.isRegistered<DoctorHomeController>()) {
        final ctrl = Get.find<DoctorHomeController>();
        ctrl.fetchDashboard();
        ctrl.fetchPendingAppointments();
      }
      final patientName = data['patientName'] ?? 'A patient';
      const title = 'Appointment Cancelled';
      final body = '$patientName cancelled their appointment.';
      PushNotificationService.showAlert(title: title, body: body);
      Get.snackbar(
        title,
        body,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.warning,
        colorText: AppColors.white,
        duration: const Duration(seconds: 4),
      );
    } catch (_) {}
  }

  void _onAvailabilityUpdated(dynamic _) {
    try {
      if (Get.isRegistered<DoctorController>()) {
        final ctrl = Get.find<DoctorController>();
        ctrl.fetchDoctorProfile();
        final date = ctrl.selectedDate.value;
        if (date.isNotEmpty) {
          ctrl.fetchAvailableSlots(date);
        }
      }
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().fetchTodaySlots();
      }
    } catch (_) {}
  }

  void _onPaymentConfirmed(dynamic data) {
    try {
      if (Get.isRegistered<AppointmentController>()) {
        Get.find<AppointmentController>().fetchMyAppointments();
      }
      const title = 'Payment Confirmed';
      const body = 'Payment confirmed! Awaiting doctor approval.';
      PushNotificationService.showAlert(title: title, body: body);
      Get.snackbar(
        title,
        body,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.primary,
        colorText: AppColors.white,
        duration: const Duration(seconds: 4),
      );
    } catch (_) {}
  }

  void _onPrescriptionReady(dynamic data) {
    try {
      final appointmentId = data['appointmentId'] as String?;
      const title = 'Prescription Ready';
      const body = 'Your prescription is ready.';
      PushNotificationService.showAlert(title: title, body: body);
      Get.snackbar(
        title,
        body,
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.primary,
        colorText: AppColors.white,
        duration: const Duration(seconds: 5),
        mainButton: appointmentId != null
            ? TextButton(
                onPressed: () {
                  Get.back();
                  Get.toNamed(
                    AppRoutes.prescription,
                    arguments: appointmentId,
                  );
                },
                child: Text(
                  'View',
                  style: GoogleFonts.inter(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : null,
      );
    } catch (_) {}
  }
}
