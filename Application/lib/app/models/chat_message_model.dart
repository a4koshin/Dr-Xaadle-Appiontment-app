import 'json_utils.dart';

enum ChatDeliveryStatus { sending, sent, delivered, read, failed }

ChatDeliveryStatus parseChatDeliveryStatus(dynamic value) {
  switch (value) {
    case 'sending':
      return ChatDeliveryStatus.sending;
    case 'delivered':
      return ChatDeliveryStatus.delivered;
    case 'read':
      return ChatDeliveryStatus.read;
    case 'failed':
      return ChatDeliveryStatus.failed;
    default:
      return ChatDeliveryStatus.sent;
  }
}

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.appointmentId,
    required this.senderId,
    required this.message,
    required this.createdAt,
    this.conversationId,
    this.patientId,
    this.receiverId,
    this.senderName,
    this.messageType = 'text',
    this.updatedAt,
    this.isRead = false,
    this.readAt,
    this.deliveredAt,
    this.clientMessageId,
    this.deliveryStatus = ChatDeliveryStatus.sent,
  });

  final String id;
  final String appointmentId;
  final String? conversationId;
  final String senderId;
  final String? receiverId;
  final String message;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? patientId;
  final String? senderName;
  final String messageType;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? deliveredAt;
  final String? clientMessageId;
  final ChatDeliveryStatus deliveryStatus;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String,
      appointmentId: json['appointmentId'] as String,
      conversationId: parseStringOrNull(json['conversationId']),
      senderId: json['senderId'] as String,
      receiverId: parseStringOrNull(json['receiverId']),
      message: json['message'] as String,
      createdAt: parseDateTime(json['createdAt']),
      updatedAt: parseDateTimeOrNull(json['updatedAt']),
      patientId: parseStringOrNull(json['patientId']),
      senderName: parseStringOrNull(json['senderName']),
      messageType: parseStringOrNull(json['messageType']) ?? 'text',
      isRead: json['isRead'] == true,
      readAt: parseDateTimeOrNull(json['readAt']),
      deliveredAt: parseDateTimeOrNull(json['deliveredAt']),
      clientMessageId: parseStringOrNull(json['clientMessageId']),
      deliveryStatus: parseChatDeliveryStatus(json['deliveryStatus']),
    );
  }

  ChatMessageModel copyWith({
    String? id,
    ChatDeliveryStatus? deliveryStatus,
    bool? isRead,
    DateTime? readAt,
    DateTime? deliveredAt,
    DateTime? updatedAt,
  }) {
    return ChatMessageModel(
      id: id ?? this.id,
      appointmentId: appointmentId,
      conversationId: conversationId,
      senderId: senderId,
      receiverId: receiverId,
      message: message,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      patientId: patientId,
      senderName: senderName,
      messageType: messageType,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      clientMessageId: clientMessageId,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
    );
  }
}
