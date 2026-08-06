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
  });

  final String appointmentId;
  final DateTime scheduledAt;
  final String patientId;
  final String patientName;
  final String? patientAvatarUrl;
  final String? lastMessage;
  final DateTime? lastMessageAt;

  factory ChatConversationModel.fromJson(Map<String, dynamic> json) {
    return ChatConversationModel(
      appointmentId: json['appointmentId'] as String,
      scheduledAt: parseDateTime(json['scheduledAt']),
      patientId: json['patientId'] as String,
      patientName: json['patientName'] as String,
      patientAvatarUrl: parseStringOrNull(json['patientAvatarUrl']),
      lastMessage: json['lastMessage'] as String?,
      lastMessageAt: parseDateTimeOrNull(json['lastMessageAt']),
    );
  }
}
