import 'json_utils.dart';

class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.isRead,
    this.appointmentId,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final bool isRead;
  final String? appointmentId;
  final DateTime? createdAt;

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    bool isRead = false;
    if (json['isRead'] != null) {
      isRead = json['isRead'] as bool;
    }

    return NotificationModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      isRead: isRead,
      appointmentId: parseStringOrNull(json['appointmentId']),
      createdAt: parseDateTimeOrNull(json['createdAt']),
    );
  }
}
