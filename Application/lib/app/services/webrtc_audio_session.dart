import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../utils/webrtc_log.dart';

/// Local WebRTC media session. Media never goes through Socket.IO.
class WebrtcAudioSession {
  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;
  final List<RTCIceCandidate> _pendingIce = [];
  bool _remoteDescriptionSet = false;
  bool _video = false;
  bool muted = false;
  bool speakerOn = true;
  bool cameraEnabled = true;

  bool get isReady => _peerConnection != null;

  bool get isUsable {
    final pc = _peerConnection;
    if (pc == null) {
      return false;
    }
    final state = pc.connectionState;
    return state != RTCPeerConnectionState.RTCPeerConnectionStateClosed &&
        state != RTCPeerConnectionState.RTCPeerConnectionStateFailed;
  }

  bool get isVideo => _video;
  MediaStream? get localStream => _localStream;
  MediaStream? get remoteStream => _remoteStream;

  Future<void> start({
    required List<Map<String, dynamic>> iceServers,
    required void Function(RTCIceCandidate candidate) onIceCandidate,
    required void Function(RTCPeerConnectionState state) onConnectionState,
    void Function(MediaStream stream)? onRemoteStream,
    bool video = false,
  }) async {
    await dispose();
    _video = video;
    await _configureAppleAudio();
    final servers = iceServers.isEmpty
        ? [
            {'urls': 'stun:stun.l.google.com:19302'},
          ]
        : iceServers;
    webrtcLog(
      'peer connection created',
      extra: {
        'iceServers': servers.length,
        'stun': iceConfigHasStun(servers),
        'turn': iceConfigHasTurn(servers),
        'video': video,
      },
    );
    _peerConnection = await createPeerConnection({
      'sdpSemantics': 'unified-plan',
      'iceServers': servers,
    });

    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': video
          ? {'facingMode': 'user', 'width': 1280, 'height': 720}
          : false,
    });
    final audioTracks = _localStream!.getAudioTracks();
    final videoTracks = _localStream!.getVideoTracks();
    webrtcLog(
      'local media acquired',
      extra: {
        'audioTracks': audioTracks.length,
        'videoTracks': videoTracks.length,
        'audioEnabled': audioTracks.any((track) => track.enabled),
        'videoEnabled': videoTracks.any((track) => track.enabled),
      },
    );
    for (final track in _localStream!.getTracks()) {
      await _peerConnection!.addTrack(track, _localStream!);
      webrtcLog(
        'local track added',
        extra: {'kind': track.kind, 'enabled': track.enabled},
      );
    }

    _peerConnection!.onIceCandidate = (candidate) {
      if (candidate.candidate != null && candidate.candidate!.isNotEmpty) {
        webrtcLog(
          'ICE candidate generated',
          extra: {
            'hasSdpMid': candidate.sdpMid != null,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          },
        );
        onIceCandidate(candidate);
      }
    };
    _peerConnection!.onConnectionState = (state) {
      webrtcLog('peer connection state=$state');
      onConnectionState(state);
    };
    _peerConnection!.onIceConnectionState = (state) {
      webrtcLog('ICE connection state=$state');
    };
    _peerConnection!.onSignalingState = (state) {
      webrtcLog('signaling state=$state');
    };
    _peerConnection!.onTrack = (event) {
      webrtcLog(
        'remote track received',
        extra: {
          'kind': event.track.kind,
          'enabled': event.track.enabled,
          'streams': event.streams.length,
        },
      );
      unawaited(_attachRemoteTrack(event, onRemoteStream));
    };

    await Helper.setSpeakerphoneOn(speakerOn);
    await _configureAppleAudio();
  }

  Map<String, dynamic> _offerOptions() {
    return {'offerToReceiveAudio': 1, 'offerToReceiveVideo': _video ? 1 : 0};
  }

  Future<RTCSessionDescription> createOffer() async {
    final pc = _requirePc();
    final offer = await pc.createOffer(_offerOptions());
    await pc.setLocalDescription(offer);
    webrtcLog(
      'offer created',
      extra: {'sdpChars': offer.sdp?.length ?? 0, 'type': offer.type},
    );
    return offer;
  }

  Future<RTCSessionDescription> createAnswer(String offerSdp) async {
    final pc = _requirePc();
    await pc.setRemoteDescription(RTCSessionDescription(offerSdp, 'offer'));
    _remoteDescriptionSet = true;
    webrtcLog('remote offer set');
    await _flushIce();
    final answer = await pc.createAnswer(_offerOptions());
    await pc.setLocalDescription(answer);
    webrtcLog(
      'answer created',
      extra: {'sdpChars': answer.sdp?.length ?? 0, 'type': answer.type},
    );
    return answer;
  }

  Future<void> setRemoteAnswer(String answerSdp) async {
    final pc = _requirePc();
    await pc.setRemoteDescription(RTCSessionDescription(answerSdp, 'answer'));
    _remoteDescriptionSet = true;
    webrtcLog('remote answer set');
    await _flushIce();
  }

  Future<void> addIceCandidate(Map<String, dynamic> json) async {
    final candidate = RTCIceCandidate(
      json['candidate'] as String?,
      json['sdpMid'] as String?,
      json['sdpMLineIndex'] is num
          ? (json['sdpMLineIndex'] as num).toInt()
          : null,
    );
    if (!_remoteDescriptionSet || _peerConnection == null) {
      _pendingIce.add(candidate);
      webrtcLog(
        'ICE candidate queued',
        extra: {
          'queue': _pendingIce.length,
          'remoteDescriptionSet': _remoteDescriptionSet,
        },
      );
      return;
    }
    try {
      await _peerConnection!.addCandidate(candidate);
      webrtcLog(
        'ICE candidate added',
        extra: {
          'hasSdpMid': candidate.sdpMid != null,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        },
      );
    } catch (error) {
      webrtcLog('addIceCandidate failed', extra: {'error': error.toString()});
    }
  }

  Future<void> setMuted(bool value) async {
    muted = value;
    final tracks = _localStream?.getAudioTracks() ?? [];
    for (final track in tracks) {
      track.enabled = !value;
    }
  }

  Future<void> setSpeaker(bool value) async {
    speakerOn = value;
    await Helper.setSpeakerphoneOn(value);
    await _configureAppleAudio();
  }

  Future<void> setCameraEnabled(bool value) async {
    cameraEnabled = value;
    final tracks = _localStream?.getVideoTracks() ?? [];
    for (final track in tracks) {
      track.enabled = value;
    }
  }

  Future<void> switchCamera() async {
    final tracks = _localStream?.getVideoTracks() ?? [];
    if (tracks.isEmpty) {
      return;
    }
    await Helper.switchCamera(tracks.first);
  }

  Future<void> restartIce() async {
    await _peerConnection?.restartIce();
  }

  Future<void> dispose() async {
    _pendingIce.clear();
    _remoteDescriptionSet = false;
    _remoteStream = null;
    _video = false;
    cameraEnabled = true;
    final stream = _localStream;
    _localStream = null;
    if (stream != null) {
      for (final track in stream.getTracks()) {
        await track.stop();
      }
      await stream.dispose();
    }
    final pc = _peerConnection;
    _peerConnection = null;
    if (pc != null) {
      await pc.close();
    }
  }

  RTCPeerConnection _requirePc() {
    final pc = _peerConnection;
    if (pc == null) {
      throw StateError('WebRTC peer connection is not ready.');
    }
    return pc;
  }

  Future<void> _configureAppleAudio() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    await Helper.setAppleAudioConfiguration(
      AppleAudioConfiguration(
        appleAudioCategory: AppleAudioCategory.playAndRecord,
        appleAudioCategoryOptions: {
          AppleAudioCategoryOption.allowBluetooth,
          AppleAudioCategoryOption.allowBluetoothA2DP,
          if (speakerOn) AppleAudioCategoryOption.defaultToSpeaker,
        },
        appleAudioMode: _video
            ? AppleAudioMode.videoChat
            : AppleAudioMode.voiceChat,
      ),
    );
  }

  Future<void> _attachRemoteTrack(
    RTCTrackEvent event,
    void Function(MediaStream stream)? onRemoteStream,
  ) async {
    try {
      event.track.enabled = true;
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams.first;
      } else {
        webrtcLog(
          'remote track wrapping empty streams',
          extra: {'kind': event.track.kind},
        );
        _remoteStream ??= await createLocalMediaStream('remote');
        await _remoteStream!.addTrack(event.track);
      }
      final stream = _remoteStream;
      if (stream != null) {
        onRemoteStream?.call(stream);
      }
    } catch (error) {
      webrtcLog(
        'remote track attach failed',
        extra: {'error': error.toString()},
      );
    }
  }

  Future<void> _flushIce() async {
    final pc = _peerConnection;
    if (pc == null) {
      return;
    }
    final pending = [..._pendingIce];
    _pendingIce.clear();
    for (final candidate in pending) {
      try {
        await pc.addCandidate(candidate);
        webrtcLog('queued ICE candidate flushed');
      } catch (error) {
        webrtcLog(
          'queued addIceCandidate failed',
          extra: {'error': error.toString()},
        );
      }
    }
  }
}
