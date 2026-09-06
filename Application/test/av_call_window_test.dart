import 'package:dr_xaadle/app/models/appointment_model.dart';
import 'package:dr_xaadle/app/models/enums/appointment_status.dart';
import 'package:dr_xaadle/app/screens/patient/patient_formatters.dart';
import 'package:flutter_test/flutter_test.dart';

AppointmentModel _appt({
  required AppointmentStatus status,
  DateTime? completedAt,
  bool? canPlaceAvCallFlag,
}) {
  return AppointmentModel(
    id: 'a1',
    patientId: 'p1',
    scheduledAt: DateTime(2026, 9, 7, 10),
    slotDuration: 30,
    status: status,
    symptoms: 'x',
    severity: 1,
    duration: '30',
    agoraChannel: 'ch',
    completedAt: completedAt,
    canPlaceAvCall: canPlaceAvCallFlag,
  );
}

void main() {
  final now = DateTime(2026, 9, 7, 12);

  group('canPlaceAvCall', () {
    test('allows approved visits', () {
      expect(
        canPlaceAvCall(
          _appt(status: AppointmentStatus.approved),
          now: now,
        ),
        isTrue,
      );
    });

    test('allows completed within 24 hours', () {
      expect(
        canPlaceAvCall(
          _appt(
            status: AppointmentStatus.completed,
            completedAt: DateTime(2026, 9, 7, 11),
          ),
          now: now,
        ),
        isTrue,
      );
    });

    test('blocks completed after 24 hours', () {
      expect(
        canPlaceAvCall(
          _appt(
            status: AppointmentStatus.completed,
            completedAt: DateTime(2026, 9, 6, 11),
          ),
          now: now,
        ),
        isFalse,
      );
    });

    test('prefers API canPlaceAvCall flag when present', () {
      expect(
        canPlaceAvCall(
          _appt(
            status: AppointmentStatus.completed,
            completedAt: DateTime(2026, 9, 6, 11),
            canPlaceAvCallFlag: true,
          ),
          now: now,
        ),
        isTrue,
      );
    });

    test('chat remains available after call window ends', () {
      final expired = _appt(
        status: AppointmentStatus.completed,
        completedAt: DateTime(2026, 9, 1),
      );
      expect(canPlaceAvCall(expired, now: now), isFalse);
      expect(canChatOnAppointment(expired), isTrue);
    });
  });
}
