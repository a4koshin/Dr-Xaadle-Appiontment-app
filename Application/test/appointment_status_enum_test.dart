import 'package:dr_xaadle/app/models/enums/appointment_status.dart';
import 'package:dr_xaadle/app/models/enums/payment_status.dart';
import 'package:dr_xaadle/app/screens/patient/patient_formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppointmentStatus', () {
    test('round-trips PENDING_PAYMENT and EXPIRED', () {
      expect(
        AppointmentStatus.fromString('PENDING_PAYMENT'),
        AppointmentStatus.pendingPayment,
      );
      expect(AppointmentStatus.pendingPayment.value, 'PENDING_PAYMENT');
      expect(
        AppointmentStatus.fromString('EXPIRED'),
        AppointmentStatus.expired,
      );
      expect(AppointmentStatus.expired.value, 'EXPIRED');
    });
  });

  group('PaymentStatus', () {
    test('round-trips CANCELLED and EXPIRED', () {
      expect(
        PaymentStatus.fromString('CANCELLED'),
        PaymentStatus.cancelled,
      );
      expect(PaymentStatus.cancelled.value, 'CANCELLED');
      expect(PaymentStatus.fromString('EXPIRED'), PaymentStatus.expired);
      expect(PaymentStatus.expired.value, 'EXPIRED');
    });
  });

  group('formatStatusLabel', () {
    test('labels payment-gated statuses for patients', () {
      expect(formatStatusLabel('PENDING_PAYMENT'), 'Awaiting payment');
      expect(formatStatusLabel('PENDING'), 'Pending approval');
      expect(formatStatusLabel('EXPIRED'), 'Expired');
    });
  });
}
