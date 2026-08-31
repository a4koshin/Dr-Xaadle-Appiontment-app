import 'package:dr_xaadle/app/models/audio_call_model.dart';
import 'package:dr_xaadle/app/services/call_service.dart';
import 'package:dr_xaadle/app/services/incoming_call_android.dart';
import 'package:dr_xaadle/app/services/socket_service.dart';
import 'package:dr_xaadle/app/services/token_storage_service.dart';
import 'package:dr_xaadle/app/state/audio_call_provider.dart';
import 'package:dr_xaadle/app/state/audio_call_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats audio call duration as mm:ss', () {
    expect(
      formatAudioCallDuration(const Duration(minutes: 4, seconds: 32)),
      '04:32',
    );
    expect(formatAudioCallDuration(Duration.zero), '00:00');
  });

  test('labels call states used by the audio screen', () {
    expect(audioCallStatusLabel(AudioCallStatus.calling), 'Calling...');
    expect(
      audioCallStatusLabel(AudioCallStatus.ringing),
      'Incoming audio call',
    );
    expect(audioCallStatusLabel(AudioCallStatus.connecting), 'Connecting...');
    expect(isAudioCallTerminal(AudioCallStatus.missed), isTrue);
    expect(isAudioCallTerminal(AudioCallStatus.connected), isFalse);
  });

  test('parses signaling identity from a ring payload', () {
    final call = AudioCallModel.fromJson({
      'callId': 'call-1',
      'callerId': 'doctor-1',
      'receiverId': 'patient-1',
      'appointmentId': 'appt-1',
      'type': 'audio',
      'status': 'ringing',
      'callerName': 'Dr Xaadle',
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
      ],
    });

    expect(call.signalingIds(), {
      'callId': 'call-1',
      'callerId': 'doctor-1',
      'receiverId': 'patient-1',
    });
    expect(call.iceServers, isNotEmpty);
    expect(call.type, 'audio');
  });

  group('AudioCallProvider signaling', () {
    late FakeSocketService socket;
    late AudioCallProvider provider;

    setUp(() {
      socket = FakeSocketService();
      provider = AudioCallProvider(
        callService: FakeCallService(),
        socketService: socket,
        tokenStorage: FakeTokens(),
      );
      provider.currentUserId = 'doctor-1';
    });

    test('goes from calling to declined when the receiver rejects', () {
      provider.startOutgoing(appointmentId: 'appt-1', peerDisplayName: 'Amina');
      expect(provider.status, AudioCallStatus.calling);

      socket.onAudioCallRing!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'appointmentId': 'appt-1',
        'status': 'ringing',
      });
      socket.onAudioCallReject!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'status': 'declined',
      });

      expect(provider.status, AudioCallStatus.declined);
      expect(isAudioCallTerminal(provider.status), isTrue);
    });

    test('marks the caller busy when the receiver is in another call', () {
      socket.onAudioCallBusy!({
        'callId': 'call-2',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'appointmentId': 'appt-1',
        'status': 'busy',
      });
      expect(provider.status, AudioCallStatus.busy);
    });

    test('marks a ringing callee missed after cancel or timeout', () {
      provider.currentUserId = 'patient-1';
      socket.onAudioCallRing!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'appointmentId': 'appt-1',
        'callerName': 'Dr Xaadle',
      });
      expect(provider.status, AudioCallStatus.ringing);
      expect(provider.hasIncomingCall, isTrue);

      socket.onAudioCallEnd!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'status': 'missed',
      });
      expect(provider.status, AudioCallStatus.missed);
    });

    test('reconnects to connected after a socket drop during the call', () {
      provider.startOutgoing(appointmentId: 'appt-1', peerDisplayName: 'Amina');
      socket.onAudioCallRing!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'appointmentId': 'appt-1',
      });
      socket.onAudioCallConnected!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
      });
      expect(provider.status, AudioCallStatus.connected);

      socket.onAudioCallSocketDisconnected!();
      expect(provider.status, AudioCallStatus.reconnecting);

      socket.onAudioCallSocketConnected!();
      expect(provider.status, AudioCallStatus.connected);
    });

    test('toggles mute and speaker locally', () {
      provider.setMuted(true);
      provider.setSpeaker(false);
      expect(provider.muted, isTrue);
      expect(provider.speakerOn, isFalse);
    });

    test('starts a video call and toggles the camera', () {
      provider.startOutgoing(
        appointmentId: 'appt-1',
        peerDisplayName: 'Amina',
        type: 'video',
      );
      expect(provider.isVideoCall, isTrue);
      expect(provider.callType, 'video');

      socket.onAudioCallRing!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'appointmentId': 'appt-1',
        'type': 'video',
      });
      expect(provider.isVideoCall, isTrue);

      provider.setCameraEnabled(false);
      expect(provider.cameraEnabled, isFalse);
    });

    test('incoming video ring opens as a video call for the callee', () {
      provider.currentUserId = 'patient-1';
      socket.onAudioCallRing!({
        'callId': 'call-9',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'appointmentId': 'appt-1',
        'type': 'video',
        'callerName': 'Dr Xaadle',
      });
      expect(provider.hasIncomingCall, isTrue);
      expect(provider.isVideoCall, isTrue);
    });

    test('does not treat the caller as ready to offer until accept', () {
      provider.startOutgoing(appointmentId: 'appt-1', peerDisplayName: 'Amina');
      socket.onAudioCallRing!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'appointmentId': 'appt-1',
      });
      expect(provider.status, AudioCallStatus.calling);
      expect(provider.shouldCreateOffer, isFalse);

      socket.onAudioCallAccept!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'appointmentId': 'appt-1',
      });
      expect(provider.status, AudioCallStatus.connecting);
      expect(provider.shouldCreateOffer, isTrue);
    });

    test('buffers unmatched offer and ICE until the call is active', () {
      provider.currentUserId = 'patient-1';
      socket.onAudioCallOffer!({'callId': 'call-1', 'sdp': 'v=0-offer'});
      socket.onAudioCallIce!({
        'callId': 'call-1',
        'candidate': {
          'candidate': 'typ host',
          'sdpMid': '0',
          'sdpMLineIndex': 0,
        },
      });
      expect(provider.peekPendingOffer(), isNull);
      expect(provider.pendingIce, isEmpty);

      socket.onAudioCallRing!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'appointmentId': 'appt-1',
        'callerName': 'Dr Xaadle',
      });
      expect(provider.peekPendingOffer(), 'v=0-offer');
      expect(provider.takePendingIce(), isNotEmpty);
    });

    test(
      'keeps pending offer until it is consumed after a successful answer',
      () {
        provider.currentUserId = 'patient-1';
        socket.onAudioCallRing!({
          'callId': 'call-1',
          'callerId': 'doctor-1',
          'receiverId': 'patient-1',
          'appointmentId': 'appt-1',
        });
        socket.onAudioCallOffer!({'callId': 'call-1', 'sdp': 'v=0-offer'});
        expect(provider.peekPendingOffer(), 'v=0-offer');
        expect(provider.peekPendingOffer(), 'v=0-offer');
        provider.consumePendingOffer();
        expect(provider.peekPendingOffer(), isNull);
      },
    );

    test('drops offer and ICE that belong to a different call', () {
      provider.currentUserId = 'patient-1';
      socket.onAudioCallRing!({
        'callId': 'call-1',
        'callerId': 'doctor-1',
        'receiverId': 'patient-1',
        'appointmentId': 'appt-1',
      });
      socket.onAudioCallOffer!({'callId': 'call-other', 'sdp': 'v=0-other'});
      socket.onAudioCallIce!({
        'callId': 'call-other',
        'candidate': {
          'candidate': 'typ host',
          'sdpMid': '0',
          'sdpMLineIndex': 0,
        },
      });
      expect(provider.peekPendingOffer(), isNull);
      expect(provider.pendingIce, isEmpty);
    });

    test(
      'hydrates an incoming native call and treats an active call as busy',
      () {
        provider.currentUserId = 'patient-1';
        provider.applyIncomingFromNative(
          IncomingCallPayload.fromMap({
            'callId': 'call_123',
            'callerId': 'user_123',
            'callerName': 'Dr Xaadle',
            'callType': 'video',
            'receiverId': 'patient-1',
            'appointmentId': 'appt-1',
          }),
        );
        expect(provider.hasIncomingCall, isTrue);
        expect(provider.isVideoCall, isTrue);
        expect(provider.isInActiveCall, isFalse);

        provider.acceptIncoming();
        expect(provider.isInActiveCall, isTrue);

        provider.applyIncomingFromNative(
          IncomingCallPayload.fromMap({
            'callId': 'call-other',
            'callerId': 'other',
            'callerName': 'Amina',
            'callType': 'audio',
            'receiverId': 'patient-1',
            'appointmentId': 'appt-2',
          }),
        );
        expect(provider.activeCall?.callId, 'call_123');
      },
    );
  });
}

class FakeCallService extends Fake implements CallService {
  @override
  Future<List<Map<String, dynamic>>> getIceServers() async => [
    {'urls': 'stun:stun.l.google.com:19302'},
  ];
}

class FakeSocketService extends SocketService {}

class FakeTokens extends Fake implements TokenStorageService {
  @override
  Future<String?> getAccessToken() async => 'token';
}
