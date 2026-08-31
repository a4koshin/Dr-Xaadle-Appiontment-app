String formatAudioCallDuration(Duration duration) {
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

class AudioCallModel {
  const AudioCallModel({
    required this.callId,
    required this.callerId,
    required this.receiverId,
    required this.appointmentId,
    this.type = 'audio',
    this.status = 'ringing',
    this.peerName,
    this.peerAvatarUrl,
    this.callerName,
    this.receiverName,
    this.callerAvatarUrl,
    this.receiverAvatarUrl,
    this.iceServers = const [],
    this.direction,
    this.duration,
    this.startedAt,
  });

  final String callId;
  final String callerId;
  final String receiverId;
  final String appointmentId;
  final String type;
  final String status;
  final String? peerName;
  final String? peerAvatarUrl;
  final String? callerName;
  final String? receiverName;
  final String? callerAvatarUrl;
  final String? receiverAvatarUrl;
  final List<Map<String, dynamic>> iceServers;
  final String? direction;
  final int? duration;
  final DateTime? startedAt;

  factory AudioCallModel.fromJson(Map<String, dynamic> json) {
    return AudioCallModel(
      callId: json['callId'] as String? ?? json['id'] as String? ?? '',
      callerId: json['callerId'] as String? ?? '',
      receiverId: json['receiverId'] as String? ?? '',
      appointmentId: json['appointmentId'] as String? ?? '',
      type: json['type'] as String? ?? 'audio',
      status: json['status'] as String? ?? 'ringing',
      peerName: json['peerName'] as String?,
      peerAvatarUrl: json['peerAvatarUrl'] as String?,
      callerName: json['callerName'] as String?,
      receiverName: json['receiverName'] as String?,
      callerAvatarUrl: json['callerAvatarUrl'] as String?,
      receiverAvatarUrl: json['receiverAvatarUrl'] as String?,
      iceServers: _iceServers(json['iceServers']),
      direction: json['direction'] as String?,
      duration: json['duration'] is num
          ? (json['duration'] as num).toInt()
          : null,
      startedAt: json['startedAt'] is String
          ? DateTime.tryParse(json['startedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> signalingIds() {
    return {'callId': callId, 'callerId': callerId, 'receiverId': receiverId};
  }
}

List<Map<String, dynamic>> _iceServers(dynamic value) {
  if (value is! List) {
    return const [];
  }
  return [
    for (final item in value)
      if (item is Map) Map<String, dynamic>.from(item),
  ];
}
