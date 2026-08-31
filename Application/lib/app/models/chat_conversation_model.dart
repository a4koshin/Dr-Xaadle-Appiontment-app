import 'json_utils.dart';

class ChatConversationModel {
  const ChatConversationModel({
    required this.appointmentId,
    required this.scheduledAt,
    required this.patientId,
    required this.patientName,
    this.patientAvatarUrl,
    this.lastMessage,
    this.lastMessageAt,
    this.unreadCount = 0,
    this.peerUserId,
    this.peerOnline = false,
    this.peerLastSeen,
  });

  final String appointmentId;
  final DateTime scheduledAt;
  final String patientId;
  final String patientName;
  final String? patientAvatarUrl;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final String? peerUserId;
  final bool peerOnline;
  final DateTime? peerLastSeen;

  factory ChatConversationModel.fromJson(Map<String, dynamic> json) {
    return ChatConversationModel(
      appointmentId: json['appointmentId'] as String,
      scheduledAt: parseDateTime(json['scheduledAt']),
      patientId: json['patientId'] as String,
      patientName: json['patientName'] as String,
      patientAvatarUrl: parseStringOrNull(json['patientAvatarUrl']),
      lastMessage: json['lastMessage'] as String?,
      lastMessageAt: parseDateTimeOrNull(json['lastMessageAt']),
      unreadCount: json['unreadCount'] is num
          ? (json['unreadCount'] as num).toInt()
          : 0,
      peerUserId: parseStringOrNull(json['peerUserId']),
      peerOnline: json['peerOnline'] == true,
      peerLastSeen: parseDateTimeOrNull(json['peerLastSeen']),
    );
  }

  ChatConversationModel copyWith({
    String? appointmentId,
    DateTime? scheduledAt,
    String? patientId,
    String? patientName,
    String? patientAvatarUrl,
    String? lastMessage,
    DateTime? lastMessageAt,
    int? unreadCount,
    String? peerUserId,
    bool? peerOnline,
    DateTime? peerLastSeen,
  }) {
    return ChatConversationModel(
      appointmentId: appointmentId ?? this.appointmentId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      patientAvatarUrl: patientAvatarUrl ?? this.patientAvatarUrl,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      peerUserId: peerUserId ?? this.peerUserId,
      peerOnline: peerOnline ?? this.peerOnline,
      peerLastSeen: peerLastSeen ?? this.peerLastSeen,
    );
  }
}
