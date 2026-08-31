import 'api_client.dart';
import 'api_response_parser.dart';
import '../models/chat_conversation_model.dart';
import '../models/chat_message_model.dart';

/// Chat REST API: conversations, history, send fallback, and read receipts.
class ChatService {
  ChatService({required this.apiClient});

  final ApiClient apiClient;

  Future<List<ChatConversationModel>> getConversations() async {
    final response = await apiClient.dio.get('/chat/conversations');
    final list = ApiResponseParser.readList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(ChatConversationModel.fromJson)
        .toList();
  }

  Future<List<ChatMessageModel>> getMessages(
    String appointmentId, {
    DateTime? since,
  }) async {
    final response = await apiClient.dio.get(
      '/chat/$appointmentId/messages',
      queryParameters: since == null
          ? null
          : {'since': since.toUtc().toIso8601String()},
    );
    final list = ApiResponseParser.readList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(ChatMessageModel.fromJson)
        .toList();
  }

  Future<ChatMessageModel> sendMessage({
    required String appointmentId,
    required String message,
    required String clientMessageId,
    String messageType = 'text',
  }) async {
    final response = await apiClient.dio.post(
      '/chat/$appointmentId/messages',
      data: {
        'message': message,
        'clientMessageId': clientMessageId,
        'messageType': messageType,
      },
    );
    final data = ApiResponseParser.readMap(response.data);
    return ChatMessageModel.fromJson(data);
  }

  Future<void> markRead(String appointmentId) async {
    await apiClient.dio.patch('/chat/$appointmentId/read');
  }
}
