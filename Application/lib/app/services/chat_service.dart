import 'api_client.dart';
import 'api_response_parser.dart';
import '../models/chat_conversation_model.dart';
import '../models/chat_message_model.dart';

/// Chat REST API: conversations and message history.
class ChatService {
  ChatService({required ApiClient apiClient}) : apiClient = apiClient;

  final ApiClient apiClient;

  Future<List<ChatConversationModel>> getConversations() async {
    final response = await apiClient.dio.get('/chat/conversations');
    final list = ApiResponseParser.readList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(ChatConversationModel.fromJson)
        .toList();
  }

  Future<List<ChatMessageModel>> getMessages(String appointmentId) async {
    final response =
        await apiClient.dio.get('/chat/$appointmentId/messages');
    final list = ApiResponseParser.readList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(ChatMessageModel.fromJson)
        .toList();
  }
}
