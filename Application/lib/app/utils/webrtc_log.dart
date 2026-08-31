import 'package:flutter/foundation.dart';

/// Temporary structured WebRTC diagnostics. Never pass tokens, SDP bodies,
/// ICE candidate strings, or medical content.
void webrtcLog(
  String step, {
  String? callId,
  Map<String, Object?> extra = const {},
}) {
  final buffer = StringBuffer('[WEBRTC]');
  if (callId != null && callId.isNotEmpty) {
    buffer.write(' callId=$callId');
  }
  buffer.write(' $step');
  for (final entry in extra.entries) {
    if (entry.value == null) {
      continue;
    }
    buffer.write(' ${entry.key}=${entry.value}');
  }
  debugPrint(buffer.toString());
}

bool iceConfigHasStun(List<Map<String, dynamic>> iceServers) {
  return iceServers.any((server) {
    final urls = server['urls'];
    return urls.toString().contains('stun:');
  });
}

bool iceConfigHasTurn(List<Map<String, dynamic>> iceServers) {
  return iceServers.any((server) {
    final urls = server['urls'];
    return urls.toString().contains('turn:');
  });
}
