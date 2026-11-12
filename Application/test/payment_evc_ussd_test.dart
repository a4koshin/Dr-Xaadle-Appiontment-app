import 'package:dr_xaadle/app/models/enums/payment_status.dart';
import 'package:dr_xaadle/app/services/payment_service.dart';
import 'package:dr_xaadle/app/state/payment_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PaymentProvider EVC USSD', () {
    late FakePaymentService payments;
    late PaymentProvider provider;

    setUp(() {
      payments = FakePaymentService();
      provider = PaymentProvider(
        paymentService: payments,
        pollInterval: const Duration(milliseconds: 10),
        pollTimeout: const Duration(milliseconds: 200),
      );
      provider.setPaymentPhone('252618555014');
    });

    test('SUCCESS after polling never calls confirm/OTP', () async {
      payments.statusSequence = [
        PaymentStatus.pending,
        PaymentStatus.pending,
        PaymentStatus.success,
      ];

      final ok = await provider.payWithEvcUssd(appointmentId: 'appt-1');

      expect(ok, isTrue);
      expect(provider.phase, EvcPaymentPhase.success);
      expect(payments.initiateCount, 1);
      expect(payments.statusCalls, greaterThanOrEqualTo(3));
      expect(payments.confirmCalled, isFalse);
      expect(payments.lastOtp, isNull);
    });

    test('sync SUCCESS from initiate skips polling', () async {
      payments.initiateStatus = 'SUCCESS';

      final ok = await provider.payWithEvcUssd(appointmentId: 'appt-1');

      expect(ok, isTrue);
      expect(provider.phase, EvcPaymentPhase.success);
      expect(payments.initiateCount, 1);
      expect(payments.statusCalls, 0);
      expect(payments.confirmCalled, isFalse);
    });

    test('FAILED ends without retry purchase', () async {
      payments.statusSequence = [PaymentStatus.failed];

      final ok = await provider.payWithEvcUssd(appointmentId: 'appt-1');

      expect(ok, isFalse);
      expect(provider.phase, EvcPaymentPhase.failed);
      expect(payments.initiateCount, 1);
      expect(payments.confirmCalled, isFalse);
    });

    test(
      'timeout leaves outcome unknown and does not invent FAILED charge',
      () async {
        payments.statusSequence = [PaymentStatus.pending];

        final ok = await provider.payWithEvcUssd(appointmentId: 'appt-1');

        expect(ok, isFalse);
        expect(provider.phase, EvcPaymentPhase.timedOut);
        expect(provider.errorMessage, contains('Do not send another payment'));
        expect(payments.confirmCalled, isFalse);
      },
    );

    test('blocks duplicate initiation while awaiting USSD', () async {
      payments.holdStatus = true;
      payments.statusSequence = [PaymentStatus.pending];

      final first = provider.payWithEvcUssd(appointmentId: 'appt-1');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final second = await provider.payWithEvcUssd(appointmentId: 'appt-1');
      payments.holdStatus = false;
      await first;

      expect(second, isFalse);
      expect(payments.initiateCount, 1);
    });

    test('leave waiting does not start another initiate', () async {
      payments.holdStatus = true;
      payments.statusSequence = [PaymentStatus.pending];
      final pending = provider.payWithEvcUssd(appointmentId: 'appt-1');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      provider.abandonWaitingWithoutRetry();
      payments.holdStatus = false;
      await pending;

      expect(payments.initiateCount, 1);
      expect(payments.confirmCalled, isFalse);
    });
  });

  test('PaymentStatusSnapshot parses server status payload', () {
    final snap = PaymentStatusSnapshot.fromJson({
      'reference': 'PAY-1',
      'appointmentId': 'appt-1',
      'status': 'SUCCESS',
      'amount': 5,
      'transactionId': 'TXN-1',
      'appointmentStatus': 'PENDING',
    });
    expect(snap.status, PaymentStatus.success);
    expect(snap.amount, 5);
  });
}

class FakePaymentService extends Fake implements PaymentService {
  int initiateCount = 0;
  int statusCalls = 0;
  bool confirmCalled = false;
  String? lastOtp;
  bool holdStatus = false;
  String initiateStatus = 'PENDING';
  List<PaymentStatus> statusSequence = [PaymentStatus.success];

  @override
  Future<Map<String, dynamic>> initiatePayment({
    required String appointmentId,
    required String method,
    required String phone,
  }) async {
    initiateCount++;
    return {
      'reference': 'PAY-1',
      'amount': 5,
      'status': initiateStatus,
      'message': 'Approve the Hormuud USSD prompt on your phone.',
    };
  }

  @override
  Future<PaymentStatusSnapshot> getPaymentStatus(String reference) async {
    while (holdStatus) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    statusCalls++;
    final index = (statusCalls - 1).clamp(0, statusSequence.length - 1);
    final status = statusSequence[index];
    return PaymentStatusSnapshot(
      reference: reference,
      appointmentId: 'appt-1',
      status: status,
      amount: 5,
    );
  }
}
