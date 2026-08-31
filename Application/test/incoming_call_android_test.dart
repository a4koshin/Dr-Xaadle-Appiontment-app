import 'package:dr_xaadle/app/services/incoming_call_android.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses the safe incoming-call payload', () {
    final payload = IncomingCallPayload.fromMap({
      'type': 'incoming_call',
      'callId': 'call_123',
      'callerId': 'user_123',
      'callerName': 'Dr Xaadle',
      'callType': 'video',
      'receiverId': 'patient-1',
      'appointmentId': 'appt-1',
    });

    expect(payload.isValid, isTrue);
    expect(payload.isVideo, isTrue);
    expect(payload.callerName, 'Dr Xaadle');
    expect(payload.callId, 'call_123');
    expect(payload.toMap(), containsPair('callType', 'video'));
  });

  test(
    'maps Android and iOS native event names onto the same Flutter events',
    () {
      expect(normalizeIncomingCallEvent('incoming'), 'incoming');
      expect(normalizeIncomingCallEvent('incomingCall'), 'incoming');
      expect(normalizeIncomingCallEvent('accepted'), 'accepted');
      expect(normalizeIncomingCallEvent('callAccepted'), 'accepted');
      expect(normalizeIncomingCallEvent('declined'), 'rejected');
      expect(normalizeIncomingCallEvent('callRejected'), 'rejected');
      expect(normalizeIncomingCallEvent('ended'), 'ended');
      expect(normalizeIncomingCallEvent('callEnded'), 'ended');
      expect(normalizeIncomingCallEvent('voipToken'), 'voipToken');
    },
  );

  test('rejects incomplete incoming-call metadata', () {
    final payload = IncomingCallPayload.fromMap({
      'callerName': 'Dr Xaadle',
      'callType': 'audio',
    });
    expect(payload.isValid, isFalse);
  });
}
