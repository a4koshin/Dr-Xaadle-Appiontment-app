import 'dart:async';

import 'package:flutter/material.dart';

import '../models/audio_call_model.dart';
import '../services/call_service.dart';
import '../services/incoming_call_android.dart';
import '../services/socket_service.dart';
import '../services/token_storage_service.dart';
import '../utils/webrtc_log.dart';
import 'audio_call_status.dart';
import 'provider_error_helper.dart';

/// Signaling and call-lifecycle state for one-to-one WebRTC audio calls.
class AudioCallProvider extends ChangeNotifier {
  AudioCallProvider({
    required this.callService,
    required this.socketService,
    required this.tokenStorage,
  }) {
    socketService.tokenProvider = tokenStorage.getAccessToken;
    socketService.onAudioCallRing = _onRing;
    socketService.onAudioCallAccept = _onAccept;
    socketService.onAudioCallReject = _handleReject;
    socketService.onAudioCallBusy = _onBusy;
    socketService.onAudioCallCancel = _onCancel;
    socketService.onAudioCallOffer = _onOffer;
    socketService.onAudioCallAnswer = _onAnswer;
    socketService.onAudioCallIce = _onIce;
    socketService.onAudioCallConnected = _onConnected;
    socketService.onAudioCallEnd = _onEnd;
    socketService.onAudioCallSocketConnected = _onSocketConnected;
    socketService.onAudioCallSocketDisconnected = _onSocketDisconnected;
  }

  final CallService callService;
  final SocketService socketService;
  final TokenStorageService tokenStorage;

  AudioCallStatus status = AudioCallStatus.idle;
  AudioCallModel? activeCall;
  String? currentUserId;
  String? peerName;
  String? peerAvatarUrl;
  String? errorMessage;
  String? pendingOfferSdp;
  String? pendingAnswerSdp;
  String? pendingOfferCallId;
  String? pendingAnswerCallId;
  final List<Map<String, dynamic>> pendingIce = [];
  final Map<String, List<Map<String, dynamic>>> _heldIceByCallId = {};
  String? _lastSentOfferSdp;
  String? _lastSentAnswerSdp;
  List<Map<String, dynamic>> iceServers = [];
  bool isCaller = false;
  bool muted = false;
  bool speakerOn = true;
  bool cameraEnabled = true;
  bool callUiMinimized = false;
  String callType = 'audio';

  bool get hasIncomingCall =>
      status == AudioCallStatus.ringing && activeCall != null && !isCaller;

  bool get isVideoCall => callType == 'video';

  /// Caller must wait for `call:accept` before creating/sending the offer.
  bool get shouldCreateOffer =>
      isCaller && activeCall != null && status == AudioCallStatus.connecting;

  bool get isInActiveCall =>
      status == AudioCallStatus.calling ||
      status == AudioCallStatus.connecting ||
      status == AudioCallStatus.connected ||
      status == AudioCallStatus.reconnecting;

  IncomingCallPayload? _pendingNativeAccept;

  void connect(String userId) {
    currentUserId = userId;
    unawaited(socketService.connectAudioCall(userId));
  }

  void disconnect() {
    socketService.disconnectAudioCall();
    currentUserId = null;
    reset();
  }

  Future<void> startOutgoing({
    required String appointmentId,
    required String peerDisplayName,
    String? peerAvatar,
    String type = 'audio',
  }) async {
    if (status != AudioCallStatus.idle && !isAudioCallTerminal(status)) {
      errorMessage = 'You are already in a call.';
      notifyListeners();
      return;
    }

    reset();
    isCaller = true;
    callType = type == 'video' ? 'video' : 'audio';
    peerName = peerDisplayName;
    peerAvatarUrl = peerAvatar;
    status = AudioCallStatus.calling;
    errorMessage = null;
    notifyListeners();
    socketService.emitAudioCall('call:initiate', {
      'appointmentId': appointmentId,
      'type': callType,
    });
    webrtcLog('call:initiate sent', extra: {'type': callType});
  }

  void applyIncomingFromNative(IncomingCallPayload payload) {
    if (!payload.isValid) {
      return;
    }
    if (isInActiveCall && activeCall?.callId != payload.callId) {
      return;
    }
    isCaller = false;
    callType = payload.isVideo ? 'video' : 'audio';
    peerName = payload.callerName;
    activeCall = AudioCallModel(
      callId: payload.callId,
      callerId: payload.callerId,
      receiverId: payload.receiverId,
      appointmentId: payload.appointmentId,
      type: payload.callType,
      status: 'ringing',
      callerName: payload.callerName,
    );
    status = AudioCallStatus.ringing;
    errorMessage = null;
    _adoptHeldIce(payload.callId);
    notifyListeners();
  }

  void acceptIncomingFromNative() {
    if (socketService.isAudioCallConnected) {
      acceptIncoming();
      return;
    }
    _pendingNativeAccept = activeCall == null
        ? null
        : IncomingCallPayload(
            callId: activeCall!.callId,
            callerId: activeCall!.callerId,
            callerName: peerName ?? 'Dr Xaadle',
            callType: callType,
            receiverId: activeCall!.receiverId,
            appointmentId: activeCall!.appointmentId,
          );
    webrtcLog(
      'native accept queued until /call socket connects',
      callId: activeCall?.callId,
    );
  }

  void acceptIncoming() {
    final call = activeCall;
    if (call == null) {
      return;
    }
    isCaller = false;
    status = AudioCallStatus.connecting;
    errorMessage = null;
    notifyListeners();
    socketService.emitAudioCall('call:accept', call.signalingIds());
    webrtcLog('call:accept sent', callId: call.callId);
  }

  void rejectIncoming() {
    final call = activeCall;
    if (call == null) {
      return;
    }
    socketService.emitAudioCall('call:reject', call.signalingIds());
    status = AudioCallStatus.declined;
    notifyListeners();
  }

  void cancelOutgoing() {
    final call = activeCall;
    if (call == null) {
      status = AudioCallStatus.idle;
      notifyListeners();
      return;
    }
    socketService.emitAudioCall('call:cancel', call.signalingIds());
    status = AudioCallStatus.ended;
    notifyListeners();
  }

  void hangUp() {
    final call = activeCall;
    if (call == null) {
      status = AudioCallStatus.ended;
      notifyListeners();
      return;
    }
    socketService.emitAudioCall('call:end', call.signalingIds());
    status = AudioCallStatus.ended;
    notifyListeners();
  }

  void sendOffer(String sdp, {bool resent = false}) {
    final call = activeCall;
    if (call == null) {
      return;
    }
    _lastSentOfferSdp = sdp;
    socketService.emitAudioCall('call:offer', {
      ...call.signalingIds(),
      'sdp': sdp,
    });
    webrtcLog(
      resent ? 'offer resent' : 'offer sent',
      callId: call.callId,
      extra: {'sdpChars': sdp.length},
    );
  }

  void sendAnswer(String sdp, {bool resent = false}) {
    final call = activeCall;
    if (call == null) {
      return;
    }
    _lastSentAnswerSdp = sdp;
    socketService.emitAudioCall('call:answer', {
      ...call.signalingIds(),
      'sdp': sdp,
    });
    webrtcLog(
      resent ? 'answer resent' : 'answer sent',
      callId: call.callId,
      extra: {'sdpChars': sdp.length},
    );
  }

  void sendIce(Map<String, dynamic> candidate) {
    final call = activeCall;
    if (call == null) {
      return;
    }
    socketService.emitAudioCall('call:ice-candidate', {
      ...call.signalingIds(),
      'candidate': candidate,
    });
    webrtcLog(
      'ICE candidate sent',
      callId: call.callId,
      extra: {
        'hasSdpMid': candidate['sdpMid'] != null,
        'sdpMLineIndex': candidate['sdpMLineIndex'],
      },
    );
  }

  void notifyConnected() {
    final call = activeCall;
    if (call == null) {
      return;
    }
    if (status != AudioCallStatus.connected) {
      status = AudioCallStatus.connected;
      notifyListeners();
    }
    socketService.emitAudioCall('call:connected', call.signalingIds());
  }

  void notifyFailed(String message) {
    errorMessage = message;
    status = AudioCallStatus.failed;
    final call = activeCall;
    if (call != null) {
      socketService.emitAudioCall('call:end', call.signalingIds());
    }
    notifyListeners();
  }

  void setReconnecting(bool value) {
    if (status == AudioCallStatus.connected && value) {
      status = AudioCallStatus.reconnecting;
      notifyListeners();
    } else if (status == AudioCallStatus.reconnecting && !value) {
      status = AudioCallStatus.connected;
      notifyListeners();
    }
  }

  void setMuted(bool value) {
    muted = value;
    notifyListeners();
  }

  void setSpeaker(bool value) {
    speakerOn = value;
    notifyListeners();
  }

  void setCameraEnabled(bool value) {
    cameraEnabled = value;
    notifyListeners();
  }

  void setCallUiMinimized(bool value) {
    if (callUiMinimized == value) {
      return;
    }
    callUiMinimized = value;
    notifyListeners();
  }

  void reset() {
    status = AudioCallStatus.idle;
    activeCall = null;
    peerName = null;
    peerAvatarUrl = null;
    errorMessage = null;
    pendingOfferSdp = null;
    pendingAnswerSdp = null;
    pendingOfferCallId = null;
    pendingAnswerCallId = null;
    pendingIce.clear();
    _heldIceByCallId.clear();
    _lastSentOfferSdp = null;
    _lastSentAnswerSdp = null;
    iceServers = [];
    isCaller = false;
    muted = false;
    speakerOn = true;
    cameraEnabled = true;
    callType = 'audio';
    callUiMinimized = false;
    _pendingNativeAccept = null;
    notifyListeners();
  }

  void _onRing(Map<String, dynamic> data) {
    final call = AudioCallModel.fromJson(data);
    if (call.callId.isEmpty) {
      return;
    }
    _applyIceServers(call.iceServers);
    activeCall = call;
    if (call.type == 'video' || call.type == 'audio') {
      callType = call.type;
    }
    if (call.callerId == currentUserId) {
      isCaller = true;
      status = AudioCallStatus.calling;
      peerName = call.receiverName ?? peerName;
      peerAvatarUrl = call.receiverAvatarUrl ?? peerAvatarUrl;
    } else {
      isCaller = false;
      status = AudioCallStatus.ringing;
      peerName = call.callerName ?? peerName ?? 'Incoming call';
      peerAvatarUrl = call.callerAvatarUrl ?? peerAvatarUrl;
    }
    errorMessage = null;
    _adoptHeldIce(call.callId);
    notifyListeners();
    webrtcLog(
      'call:ring',
      callId: call.callId,
      extra: {
        'isCaller': isCaller,
        'status': status.name,
        'iceServers': iceServers.length,
        'stun': iceConfigHasStun(iceServers),
        'turn': iceConfigHasTurn(iceServers),
      },
    );
  }

  void _onAccept(Map<String, dynamic> data) {
    final call = AudioCallModel.fromJson(data);
    if (activeCall == null || call.callId != activeCall!.callId) {
      webrtcLog(
        'call:accept ignored (callId mismatch)',
        extra: {
          'incomingCallId': call.callId,
          'activeCallId': activeCall?.callId,
        },
      );
      return;
    }
    _applyIceServers(call.iceServers);
    activeCall = call;
    status = AudioCallStatus.connecting;
    _adoptHeldIce(call.callId);
    notifyListeners();
    webrtcLog(
      'call:accept received',
      callId: call.callId,
      extra: {'isCaller': isCaller, 'status': status.name},
    );
  }

  void _handleReject(Map<String, dynamic> data) {
    if (!_isCurrentCall(data)) {
      return;
    }
    status = AudioCallStatus.declined;
    errorMessage = 'Call declined';
    notifyListeners();
  }

  void _onBusy(Map<String, dynamic> data) {
    final call = AudioCallModel.fromJson(data);
    activeCall = call;
    status = AudioCallStatus.busy;
    errorMessage = 'The other person is on another call.';
    notifyListeners();
  }

  void _onCancel(Map<String, dynamic> data) {
    if (!_isCurrentCall(data) && status != AudioCallStatus.ringing) {
      return;
    }
    status = AudioCallStatus.missed;
    notifyListeners();
  }

  void _onOffer(Map<String, dynamic> data) {
    final callId = data['callId'] as String?;
    final sdp = data['sdp'] as String?;
    if (callId == null || sdp == null || sdp.isEmpty) {
      return;
    }
    if (activeCall != null && callId != activeCall!.callId) {
      webrtcLog(
        'offer dropped (callId mismatch)',
        extra: {'incomingCallId': callId, 'activeCallId': activeCall?.callId},
      );
      return;
    }
    pendingOfferSdp = sdp;
    pendingOfferCallId = callId;
    webrtcLog(
      activeCall == null ? 'offer buffered' : 'offer received',
      callId: callId,
      extra: {'sdpChars': sdp.length},
    );
    notifyListeners();
  }

  void _onAnswer(Map<String, dynamic> data) {
    final callId = data['callId'] as String?;
    final sdp = data['sdp'] as String?;
    if (callId == null || sdp == null || sdp.isEmpty) {
      return;
    }
    if (activeCall != null && callId != activeCall!.callId) {
      webrtcLog(
        'answer dropped (callId mismatch)',
        extra: {'incomingCallId': callId, 'activeCallId': activeCall?.callId},
      );
      return;
    }
    pendingAnswerSdp = sdp;
    pendingAnswerCallId = callId;
    webrtcLog(
      activeCall == null ? 'answer buffered' : 'answer received',
      callId: callId,
      extra: {'sdpChars': sdp.length},
    );
    notifyListeners();
  }

  void _onIce(Map<String, dynamic> data) {
    final callId = data['callId'] as String?;
    final candidate = data['candidate'];
    if (candidate is! Map) {
      return;
    }
    final ice = Map<String, dynamic>.from(candidate);
    if (activeCall != null && callId != activeCall!.callId) {
      webrtcLog(
        'ICE candidate dropped (callId mismatch)',
        extra: {'incomingCallId': callId, 'activeCallId': activeCall?.callId},
      );
      return;
    }
    if (activeCall == null) {
      if (callId == null) {
        return;
      }
      (_heldIceByCallId[callId] ??= []).add(ice);
      webrtcLog(
        'ICE candidate buffered',
        callId: callId,
        extra: {
          'queue': _heldIceByCallId[callId]!.length,
          'hasSdpMid': ice['sdpMid'] != null,
          'sdpMLineIndex': ice['sdpMLineIndex'],
        },
      );
      return;
    }
    pendingIce.add(ice);
    webrtcLog(
      'ICE candidate received',
      callId: activeCall?.callId,
      extra: {
        'queue': pendingIce.length,
        'hasSdpMid': ice['sdpMid'] != null,
        'sdpMLineIndex': ice['sdpMLineIndex'],
      },
    );
    notifyListeners();
  }

  void _onConnected(Map<String, dynamic> data) {
    if (!_isCurrentCall(data)) {
      return;
    }
    status = AudioCallStatus.connected;
    notifyListeners();
  }

  void _onEnd(Map<String, dynamic> data) {
    if (activeCall != null && !_isCurrentCall(data) && data['callId'] != null) {
      return;
    }
    final remoteStatus = data['status'] as String?;
    errorMessage = data['message'] as String?;
    status = _statusFromRemote(remoteStatus);
    notifyListeners();
  }

  void _onSocketConnected() {
    if (status == AudioCallStatus.reconnecting) {
      status = AudioCallStatus.connected;
      notifyListeners();
    }
    final pending = _pendingNativeAccept;
    if (pending != null && activeCall?.callId == pending.callId) {
      _pendingNativeAccept = null;
      acceptIncoming();
    }
    _resendConnectingSdp();
  }

  void _onSocketDisconnected() {
    if (status == AudioCallStatus.connected) {
      status = AudioCallStatus.reconnecting;
      notifyListeners();
    }
  }

  bool _isCurrentCall(Map<String, dynamic> data) {
    final callId = data['callId'] as String?;
    return activeCall != null && callId == activeCall!.callId;
  }

  void _applyIceServers(List<Map<String, dynamic>> servers) {
    if (servers.isNotEmpty) {
      iceServers = servers;
    }
  }

  void _adoptHeldIce(String callId) {
    final held = _heldIceByCallId.remove(callId);
    if (held == null || held.isEmpty) {
      return;
    }
    pendingIce.addAll(held);
    webrtcLog(
      'buffered ICE adopted',
      callId: callId,
      extra: {'count': held.length},
    );
  }

  void _resendConnectingSdp() {
    if (status != AudioCallStatus.connecting || activeCall == null) {
      return;
    }
    if (isCaller && _lastSentOfferSdp != null) {
      sendOffer(_lastSentOfferSdp!, resent: true);
    } else if (!isCaller && _lastSentAnswerSdp != null) {
      sendAnswer(_lastSentAnswerSdp!, resent: true);
    }
  }

  AudioCallStatus _statusFromRemote(String? value) {
    switch (value) {
      case 'declined':
        return AudioCallStatus.declined;
      case 'busy':
        return AudioCallStatus.busy;
      case 'missed':
        return AudioCallStatus.missed;
      case 'failed':
        return AudioCallStatus.failed;
      case 'ended':
        return AudioCallStatus.ended;
      default:
        if (errorMessage != null && errorMessage!.isNotEmpty) {
          return AudioCallStatus.failed;
        }
        return AudioCallStatus.ended;
    }
  }

  List<Map<String, dynamic>> takePendingIce() {
    final queued = [...pendingIce];
    pendingIce.clear();
    return queued;
  }

  String? peekPendingOffer() {
    final call = activeCall;
    if (call == null || pendingOfferCallId != call.callId) {
      return null;
    }
    return pendingOfferSdp;
  }

  void consumePendingOffer() {
    pendingOfferSdp = null;
    pendingOfferCallId = null;
  }

  String? takePendingOffer() {
    return peekPendingOffer();
  }

  String? peekPendingAnswer() {
    final call = activeCall;
    if (call == null || pendingAnswerCallId != call.callId) {
      return null;
    }
    return pendingAnswerSdp;
  }

  void consumePendingAnswer() {
    pendingAnswerSdp = null;
    pendingAnswerCallId = null;
  }

  String? takePendingAnswer() {
    return peekPendingAnswer();
  }

  Future<void> ensureIceServers() async {
    if (iceServers.isNotEmpty) {
      return;
    }
    try {
      iceServers = await callService.getIceServers();
    } catch (error) {
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
    }
  }
}
