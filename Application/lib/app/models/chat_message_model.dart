import 'json_utils.dart';

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.appointmentId,
    required this.senderId,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String appointmentId;
  final String senderId;
  final String message;
  final DateTime createdAt;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String,
      appointmentId: json['appointmentId'] as String,
      senderId: json['senderId'] as String,
      message: json['message'] as String,
      createdAt: parseDateTime(json['createdAt']),
    );
  }
}
