import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import '../constants/appConstants.dart';
import '../../controllers/appointmentController.dart';
import '../../controllers/authController.dart';
import '../../controllers/doctorHomeController.dart';
import '../../app/routes/appRoutes.dart';
import '../../app/theme/appColors.dart';

class SocketClient {
  static final SocketClient instance = SocketClient._();
  SocketClient._();

  IO.Socket? _socket;

  void connect(String userId) {
    // If already connected, just (re-)join the user's room
    if (_socket != null && _socket!.connected) {
      _socket!.emit('join', {'userId': userId});
      return;
    }

    // Dispose any stale socket before creating a new one
    _socket?.disconnect();
    _socket?.dispose();

    final socketUrl = AppConstants.baseUrl.replaceFirst('/api', '');

    _socket = IO.io(socketUrl, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
    });

    _socket!.connect();

    _socket!.onConnect((_) {
      _socket!.emit('join', {'userId': userId});
    });

    _socket!.on('appointment:new', _onAppointmentNew);
    _socket!.on('appointment:approved', _onAppointmentApproved);
    _socket!.on('appointment:declined', _onAppointmentDeclined);
    _socket!.on('appointment:cancelled', _onAppointmentCancelled);
    _socket!.on('payment:confirmed', _onPaymentConfirmed);
    _socket!.on('prescription:ready', _onPrescriptionReady);
    _socket!.on('call:incoming', _onCallIncoming);
  }

  void disconnect() {
    _socket?.disconnect();
    _socket = null;
  }

  void _onAppointmentNew(dynamic data) {
    try {
      if (Get.isRegistered<DoctorHomeController>()) {
        final ctrl = Get.find<DoctorHomeController>();
        ctrl.fetchDashboard();
        ctrl.fetchPendingAppointments();
      }
      final patientName = data['patientName'] ?? 'A patient';
      Get.snackbar(
        'New Appointment',
        'New appointment from $patientName',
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
      Get.snackbar(
        'Appointment Approved',
        'Your appointment has been approved!',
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
      Get.snackbar(
        'Appointment Declined',
        'Appointment declined. Please rebook.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.error,
        colorText: AppColors.white,
        duration: const Duration(seconds: 4),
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
      Get.snackbar(
        'Appointment Cancelled',
        '$patientName cancelled their appointment.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.warning,
        colorText: AppColors.white,
        duration: const Duration(seconds: 4),
      );
    } catch (_) {}
  }

  void _onPaymentConfirmed(dynamic data) {
    try {
      if (Get.isRegistered<AppointmentController>()) {
        Get.find<AppointmentController>().fetchMyAppointments();
      }
      Get.snackbar(
        'Payment Confirmed',
        'Payment confirmed! Awaiting doctor approval.',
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
      Get.snackbar(
        'Prescription Ready',
        'Your prescription is ready.',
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

  void _onCallIncoming(dynamic data) {
    final appointmentId = data['appointmentId'] as String?;
    if (appointmentId == null) return;

    final isDoctor = Get.isRegistered<AuthController>()
        ? (Get.find<AuthController>().user.value?.isDoctor ?? false)
        : false;

    // asAlarm: true forces AVAudioSessionCategoryPlayback on iOS,
    // bypassing the silent switch so the ringtone is always audible.
    try {
      FlutterRingtonePlayer().playRingtone(looping: true, asAlarm: true);
    } catch (_) {}

    // Show dialog on the next frame so the navigator context is guaranteed ready.
    // Separate try/catch so a ringtone failure never suppresses the visual alert.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        // Dismiss any stale incoming-call dialog before showing a new one
        if (Get.isDialogOpen ?? false) Get.back();
        Get.dialog(
          _IncomingCallDialog(appointmentId: appointmentId, isDoctor: isDoctor),
          barrierDismissible: false,
        );
      } catch (_) {}
    });
  }
}

class _IncomingCallDialog extends StatelessWidget {
  final String appointmentId;
  final bool isDoctor;
  const _IncomingCallDialog({
    required this.appointmentId,
    required this.isDoctor,
  });

  void _stopRingtone() {
    try {
      FlutterRingtonePlayer().stop();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.dark,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pulsing icon
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.video_call_rounded,
                color: AppColors.primary,
                size: 36,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Incoming Call',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isDoctor
                  ? 'Your patient is waiting for you'
                  : 'Your doctor is calling you',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textHint,
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                // Decline
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _stopRingtone();
                      Get.back();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.call_end_rounded,
                            color: AppColors.error,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Decline',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Accept — routes to the correct call page for the user's role
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _stopRingtone();
                      Get.back();
                      Get.toNamed(
                        isDoctor
                            ? AppRoutes.doctorCall
                            : AppRoutes.patientCall,
                        arguments: appointmentId,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.call_rounded,
                            color: AppColors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Accept',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
