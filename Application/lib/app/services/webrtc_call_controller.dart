import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../models/audio_call_model.dart';
import '../state/audio_call_provider.dart';
import '../state/audio_call_status.dart';
import '../utils/webrtc_log.dart';
import 'webrtc_audio_session.dart';

/// Keeps the WebRTC media session alive when the call screen is minimized.
class WebrtcCallController extends ChangeNotifier {
  WebrtcCallController();

  final WebrtcAudioSession session = WebrtcAudioSession();
  RTCVideoRenderer? localRenderer;
  RTCVideoRenderer? remoteRenderer;

  AudioCallProvider? _provider;
  VoidCallback? _providerListener;
  Timer? _ticker;
  DateTime? _connectedAt;
  Duration elapsed = Duration.zero;

  bool video = false;
  bool _starting = false;
  bool ending = false;
  bool _offerSent = false;
  bool _answerSent = false;
  bool _remoteAnswerApplied = false;
  bool _pumping = false;
  bool _pumpQueued = false;
  bool _loggedWaitingForOffer = false;
  bool _hasRemoteVideo = false;
  bool frontCamera = true;
  String? boundCallId;

  bool get hasRemoteVideo => _hasRemoteVideo;

  Future<void> bind({
    required AudioCallProvider provider,
    required bool videoCall,
  }) async {
    final callId = provider.activeCall?.callId;
    final canReuseSession = callId != null &&
        boundCallId == callId &&
        session.isUsable &&
        video == videoCall;

    if (_provider == provider && canReuseSession) {
      if (_providerListener == null) {
        _providerListener = () => unawaited(pumpSignaling());
        provider.addListener(_providerListener!);
      }
      _provider = provider;
      return;
    }

    await unbind(keepSession: false);
    if (session.isReady) {
      await disposeSession();
      resetPumpState();
    }

    _provider = provider;
    video = videoCall;
    boundCallId = callId;
    _providerListener = () => unawaited(pumpSignaling());
    provider.addListener(_providerListener!);
    notifyListeners();
  }

  Future<void> unbind({bool keepSession = false}) async {
    _provider?.removeListener(_providerListener ?? () {});
    _providerListener = null;
    _provider = null;
    if (!keepSession) {
      await disposeSession();
    }
    notifyListeners();
  }

  Future<void> ensureVideoRenderers() async {
    localRenderer ??= RTCVideoRenderer()..initialize();
    remoteRenderer ??= RTCVideoRenderer()..initialize();
    if (session.localStream != null) {
      localRenderer!.srcObject = session.localStream;
    }
    if (session.remoteStream != null) {
      remoteRenderer!.srcObject = session.remoteStream;
    }
  }

  Future<void> bootstrap(AudioCallProvider provider) async {
    await bind(provider: provider, videoCall: video);
    if (video) {
      await ensureVideoRenderers();
    }
    await provider.ensureIceServers();
    await startSession(provider);
    await pumpSignaling();
  }

  Future<void> startSession(AudioCallProvider provider) async {
    if (_starting) {
      return;
    }
    if (session.isReady && session.isUsable) {
      return;
    }
    if (session.isReady) {
      await disposeSession();
      resetPumpState();
    }
    _starting = true;
    try {
      await session.start(
        video: video,
        iceServers: provider.iceServers,
        onIceCandidate: (candidate) {
          provider.sendIce({
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          });
        },
        onRemoteStream: video
            ? (stream) {
                webrtcLog(
                  'remote stream attached to controller',
                  extra: {
                    'audioTracks': stream.getAudioTracks().length,
                    'videoTracks': stream.getVideoTracks().length,
                  },
                );
                remoteRenderer?.srcObject = stream;
                _hasRemoteVideo = stream.getVideoTracks().isNotEmpty;
                notifyListeners();
              }
            : null,
        onConnectionState: (state) {
          if (ending) {
            return;
          }
          if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
            _startTimer(provider);
            provider.notifyConnected();
            provider.setReconnecting(false);
          } else if (state ==
              RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
            provider.setReconnecting(true);
            unawaited(session.restartIce());
          } else if (state ==
              RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
            provider.notifyFailed(
              video
                  ? 'The video connection failed.'
                  : 'The audio connection failed.',
            );
          }
        },
      );
      if (video) {
        localRenderer?.srcObject = session.localStream;
      }
      await session.setMuted(provider.muted);
      await session.setSpeaker(provider.speakerOn);
      if (video) {
        await session.setCameraEnabled(provider.cameraEnabled);
      }
      notifyListeners();
    } finally {
      _starting = false;
    }
  }

  Future<void> pumpSignaling() async {
    final provider = _provider;
    if (provider == null) {
      return;
    }
    if (_pumping) {
      _pumpQueued = true;
      return;
    }
    _pumping = true;
    try {
      do {
        _pumpQueued = false;
        await _pumpSignalingOnce(provider);
      } while (_pumpQueued && !ending);
    } finally {
      _pumping = false;
    }
  }

  Future<void> _pumpSignalingOnce(AudioCallProvider provider) async {
    if (!session.isReady) {
      return;
    }

    if (provider.shouldCreateOffer && !_offerSent) {
      _offerSent = true;
      try {
        final offer = await session.createOffer();
        if (offer.sdp != null) {
          provider.sendOffer(offer.sdp!);
        } else {
          _offerSent = false;
          _pumpQueued = true;
        }
      } catch (_) {
        _offerSent = false;
        _pumpQueued = true;
      }
    }

    final offerSdp = provider.peekPendingOffer();
    if (!provider.isCaller && offerSdp != null && !_answerSent) {
      try {
        final answer = await session.createAnswer(offerSdp);
        if (answer.sdp != null) {
          _answerSent = true;
          provider.sendAnswer(answer.sdp!);
          provider.consumePendingOffer();
        }
      } catch (_) {}
    } else if (!provider.isCaller &&
        offerSdp == null &&
        !_answerSent &&
        provider.status == AudioCallStatus.connecting &&
        !_loggedWaitingForOffer) {
      _loggedWaitingForOffer = true;
    }

    final answerSdp = provider.peekPendingAnswer();
    if (provider.isCaller && answerSdp != null && !_remoteAnswerApplied) {
      try {
        await session.setRemoteAnswer(answerSdp);
        _remoteAnswerApplied = true;
        provider.consumePendingAnswer();
      } catch (_) {}
    }

    for (final candidate in provider.takePendingIce()) {
      await session.addIceCandidate(candidate);
    }
  }

  void _startTimer(AudioCallProvider provider) {
    _connectedAt ??= DateTime.now();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_connectedAt == null) {
        return;
      }
      elapsed = DateTime.now().difference(_connectedAt!);
      notifyListeners();
    });
  }

  String subtitleFor(AudioCallProvider provider) {
    if (provider.status == AudioCallStatus.connected) {
      return formatAudioCallDuration(elapsed);
    }
    return provider.errorMessage ?? audioCallStatusLabel(provider.status);
  }

  Future<void> endCall(AudioCallProvider provider) async {
    if (ending) {
      return;
    }
    ending = true;
    _ticker?.cancel();
    await unbind(keepSession: false);
    if (provider.status == AudioCallStatus.calling) {
      provider.cancelOutgoing();
    } else if (!isAudioCallTerminal(provider.status)) {
      provider.hangUp();
    }
    provider.setCallUiMinimized(false);
    provider.reset();
    ending = false;
    notifyListeners();
  }

  Future<void> disposeSession() async {
    _ticker?.cancel();
    _connectedAt = null;
    elapsed = Duration.zero;
    _offerSent = false;
    _answerSent = false;
    _remoteAnswerApplied = false;
    _loggedWaitingForOffer = false;
    _hasRemoteVideo = false;
    boundCallId = null;
    if (localRenderer != null) {
      localRenderer!.srcObject = null;
      await localRenderer!.dispose();
      localRenderer = null;
    }
    if (remoteRenderer != null) {
      remoteRenderer!.srcObject = null;
      await remoteRenderer!.dispose();
      remoteRenderer = null;
    }
    await session.dispose();
    notifyListeners();
  }

  void resetPumpState() {
    _offerSent = false;
    _answerSent = false;
    _remoteAnswerApplied = false;
    _loggedWaitingForOffer = false;
  }

  @override
  void dispose() {
    unawaited(unbind());
    super.dispose();
  }
}
