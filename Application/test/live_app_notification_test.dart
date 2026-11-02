import 'package:dr_xaadle/app/models/incoming_app_notification.dart';
import 'package:dr_xaadle/app/models/notification_model.dart';
import 'package:dr_xaadle/app/services/chat_alert_sound.dart';
import 'package:dr_xaadle/app/services/notification_service.dart';
import 'package:dr_xaadle/app/services/socket_service.dart';
import 'package:dr_xaadle/app/state/notification_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('liveNotification copy', () {
    test('maps approve and prescription titles', () {
      expect(
        liveNotificationTitleForType('APPOINTMENT_APPROVED'),
        'Appointment Approved',
      );
      expect(
        liveNotificationTitleForType('PRESCRIPTION_READY'),
        'Prescription Ready',
      );
      expect(
        liveNotificationBodyForType('PRESCRIPTION_READY'),
        contains('prescription is ready'),
      );
    });
  });

  group('NotificationProvider realtime', () {
    late FakeSocketService socket;
    late FakeNotificationService notifications;
    late FakeAlertSound sound;
    late NotificationProvider provider;

    setUp(() {
      socket = FakeSocketService();
      notifications = FakeNotificationService();
      sound = FakeAlertSound();
      provider = NotificationProvider(
        notificationService: notifications,
        socketService: socket,
        alertSound: sound,
      );
      provider.isAppResumed = true;
    });

    test('shows banner and sound for appointment approved', () {
      socket.onAppointmentApproved!({
        'appointmentId': 'appt-1',
        'scheduledAt': '2026-11-02T12:00:00.000Z',
      });

      expect(provider.incomingBanner?.type, 'APPOINTMENT_APPROVED');
      expect(provider.incomingBanner?.appointmentId, 'appt-1');
      expect(sound.playCount, 1);
      expect(notifications.loadCount, 1);
    });

    test('shows banner for prescription ready', () {
      socket.onPrescriptionReady!({
        'appointmentId': 'appt-2',
        'prescriptionId': 'rx-1',
      });

      expect(provider.incomingBanner?.type, 'PRESCRIPTION_READY');
      expect(provider.incomingBanner?.title, 'Prescription Ready');
      expect(sound.playCount, 1);
    });

    test('dedupes legacy event with notification:new for same appointment', () {
      socket.onNotificationNew!({
        'id': 'n-1',
        'type': 'APPOINTMENT_APPROVED',
        'title': 'Appointment Approved ✅',
        'body': 'Your appointment has been approved!',
        'appointmentId': 'appt-1',
        'createdAt': '2026-11-02T12:00:00.000Z',
      });
      socket.onAppointmentApproved!({
        'appointmentId': 'appt-1',
        'scheduledAt': '2026-11-02T12:00:00.000Z',
      });

      expect(provider.incomingBanner?.notificationId, 'n-1');
      expect(sound.playCount, 1);
      expect(provider.unreadCount, 1);
    });
  });
}

class FakeAlertSound extends ChatAlertSound {
  int playCount = 0;

  @override
  Future<void> play() async {
    playCount++;
  }
}

class FakeNotificationService extends Fake implements NotificationService {
  int loadCount = 0;

  @override
  Future<List<NotificationModel>> getNotifications() async {
    loadCount++;
    return <NotificationModel>[];
  }
}

class FakeSocketService extends Fake implements SocketService {
  @override
  void Function(Map<String, dynamic> data)? onNotificationNew;
  @override
  void Function(Map<String, dynamic> data)? onAppointmentApproved;
  @override
  void Function(Map<String, dynamic> data)? onAppointmentDeclined;
  @override
  void Function(Map<String, dynamic> data)? onAppointmentCancelled;
  @override
  void Function(Map<String, dynamic> data)? onAppointmentRescheduled;
  @override
  void Function(Map<String, dynamic> data)? onAppointmentNew;
  @override
  void Function(Map<String, dynamic> data)? onPrescriptionReady;
  @override
  void Function(Map<String, dynamic> data)? onPaymentConfirmed;
  @override
  void Function(Map<String, dynamic> data)? onPaymentRefunded;
}
