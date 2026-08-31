import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';

const incomingCallMethodChannelName = 'com.kooshin.dr_xaadle/incoming_call';
const incomingCallEventChannelName =
    'com.kooshin.dr_xaadle/incoming_call_events';

class IncomingCallPayload {
  const IncomingCallPayload({
    required this.callId,
    required this.callerId,
    required this.callerName,
    required this.callType,
    required this.receiverId,
    required this.appointmentId,
  });

  final String callId;
  final String callerId;
  final String callerName;
  final String callType;
  final String receiverId;
  final String appointmentId;

  bool get isVideo => callType == 'video';

  factory IncomingCallPayload.fromMap(Map<dynamic, dynamic> data) {
    return IncomingCallPayload(
      callId: data['callId'] as String? ?? '',
      callerId: data['callerId'] as String? ?? '',
      callerName: data['callerName'] as String? ?? 'Dr Xaadle',
      callType: data['callType'] as String? ?? 'audio',
      receiverId: data['receiverId'] as String? ?? '',
      appointmentId: data['appointmentId'] as String? ?? '',
    );
  }

  bool get isValid =>
      callId.isNotEmpty && callerId.isNotEmpty && receiverId.isNotEmpty;

  Map<String, dynamic> toMap() {
    return {
      'callId': callId,
      'callerId': callerId,
      'callerName': callerName,
      'callType': callType,
      'receiverId': receiverId,
      'appointmentId': appointmentId,
    };
  }
}

String normalizeIncomingCallEvent(String? type) {
  switch (type) {
    case 'incoming':
    case 'incomingCall':
      return 'incoming';
    case 'accepted':
    case 'callAccepted':
      return 'accepted';
    case 'declined':
    case 'callRejected':
      return 'rejected';
    case 'ended':
    case 'callEnded':
      return 'ended';
    case 'voipToken':
      return 'voipToken';
    default:
      return type ?? '';
  }
}

/// Native incoming-call bridge. Android uses a full-screen activity; iOS uses
/// PushKit + CallKit. Channel names stay shared so both platforms can talk to
/// the same Flutter listener.
class IncomingCallAndroid {
  IncomingCallAndroid._();

  static const _methods = MethodChannel(incomingCallMethodChannelName);
  static const _events = EventChannel(incomingCallEventChannelName);

  static Stream<Map<String, dynamic>>? _eventStream;

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get isSupported => isAndroid || isIOS;

  static Stream<Map<String, dynamic>> events() {
    _eventStream ??= _events.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return Map<String, dynamic>.from(event);
      }
      return <String, dynamic>{};
    });
    return _eventStream!;
  }

  static Future<void> syncSession({
    required String accessToken,
    required String refreshToken,
    required String userId,
  }) {
    return _invoke('syncSession', {
      'apiBaseUrl': AppConfig.baseUrl,
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'userId': userId,
    });
  }

  static Future<void> clearSession() {
    return _invoke('clearSession');
  }

  static Future<void> setForeground(bool value) {
    return _invoke('setForeground', {'value': value});
  }

  static Future<void> setInCall(bool value) {
    return _invoke('setInCall', {'value': value});
  }

  static Future<void> dismiss({String? callId}) {
    return _invoke('dismiss', {'callId': callId});
  }

  /// Starts the platform default incoming-call ringtone once.
  /// Android plays TYPE_RINGTONE. iOS reports CallKit (system ringtone).
  static Future<void> ensureIncomingRing(IncomingCallPayload payload) {
    if (!payload.isValid) {
      return Future<void>.value();
    }
    if (isIOS) {
      return _invoke('reportIncoming', payload.toMap());
    }
    return _invoke('startDefaultRingtone');
  }

  static Future<void> handoffToOverlay({String? callId}) {
    if (isIOS) {
      return Future<void>.value();
    }
    return _invoke('handoffToOverlay', {'callId': callId});
  }

  static Future<void> answerNative() {
    return _invoke('answer');
  }

  static Future<String?> getVoipToken() async {
    if (!isIOS) {
      return null;
    }
    try {
      final token = await _methods.invokeMethod<String>('getVoipToken');
      if (token == null || token.isEmpty) {
        return null;
      }
      return token;
    } on MissingPluginException {
      return null;
    } catch (error) {
      debugPrint('Incoming call getVoipToken failed: $error');
      return null;
    }
  }

  static Future<IncomingCallPayload?> consumePendingAccept() async {
    if (!isSupported) {
      return null;
    }
    try {
      final result = await _methods.invokeMethod<Map<dynamic, dynamic>>(
        'consumePendingAccept',
      );
      if (result == null) {
        return null;
      }
      final payload = IncomingCallPayload.fromMap(result);
      return payload.isValid ? payload : null;
    } on MissingPluginException {
      return null;
    } catch (error) {
      debugPrint('Incoming call pending accept failed: $error');
      return null;
    }
  }

  static Future<bool> canUseFullScreenIntent() async {
    if (!isSupported) {
      return true;
    }
    try {
      final value = await _methods.invokeMethod<bool>('canUseFullScreenIntent');
      return value ?? true;
    } on MissingPluginException {
      return true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> openFullScreenSettings() {
    return _invoke('openFullScreenSettings');
  }

  static Future<void> _invoke(
    String method, [
    Map<String, dynamic>? args,
  ]) async {
    if (!isSupported) {
      return;
    }
    try {
      await _methods.invokeMethod<void>(method, args);
    } on MissingPluginException {
      return;
    } catch (error) {
      debugPrint('Incoming call $method failed: $error');
    }
  }
}
