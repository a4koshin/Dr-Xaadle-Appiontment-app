import 'json_utils.dart';

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.appointmentId,
    required this.senderId,
    required this.message,
    required this.createdAt,
    this.patientId,
    this.senderName,
  });

  final String id;
  final String appointmentId;
  final String senderId;
  final String message;
  final DateTime createdAt;
  final String? patientId;
  final String? senderName;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String,
      appointmentId: json['appointmentId'] as String,
      senderId: json['senderId'] as String,
      message: json['message'] as String,
      createdAt: parseDateTime(json['createdAt']),
      patientId: parseStringOrNull(json['patientId']),
      senderName: parseStringOrNull(json['senderName']),
    );
  }
}
