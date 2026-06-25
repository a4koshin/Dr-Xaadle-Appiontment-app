import 'package:flutter/material.dart';

import '../models/chat_conversation_model.dart';
import '../models/chat_message_model.dart';
import '../services/chat_service.dart';
import '../services/socket_service.dart';
import 'provider_error_helper.dart';

/// Holds chat conversations, active thread messages, and socket state.
class ChatProvider extends ChangeNotifier {
  ChatProvider({
    required this.chatService,
    required this.socketService,
  }) {
    socketService.onNewChatMessage = _handleNewMessage;
    socketService.onChatError = _handleChatError;
  }

  final ChatService chatService;
  final SocketService socketService;

  List<ChatConversationModel> conversations = [];
  List<ChatMessageModel> messages = [];
  String? activeAppointmentId;
  bool isLoading = false;
  String? errorMessage;

  void connectSocket(String userId, String role) {
    socketService.connectChat(userId, role);
  }

  void disconnectSocket() {
    if (activeAppointmentId != null) {
      socketService.leaveChatRoom(activeAppointmentId!);
    }
    socketService.disconnectChat();
    activeAppointmentId = null;
    messages = [];
    conversations = [];
    notifyListeners();
  }

  Future<bool> loadConversations() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      conversations = await chatService.getConversations();
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> openConversation(String appointmentId) async {
    if (activeAppointmentId != null && activeAppointmentId != appointmentId) {
      socketService.leaveChatRoom(activeAppointmentId!);
    }

    activeAppointmentId = appointmentId;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      socketService.joinChatRoom(appointmentId);
      messages = await chatService.getMessages(appointmentId);
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  void closeConversation() {
    if (activeAppointmentId != null) {
      socketService.leaveChatRoom(activeAppointmentId!);
    }
    activeAppointmentId = null;
    messages = [];
    notifyListeners();
  }

  void sendMessage(String text) {
    final appointmentId = activeAppointmentId;
    final trimmed = text.trim();
    if (appointmentId == null || trimmed.isEmpty) {
      return;
    }

    socketService.sendChatMessage(appointmentId, trimmed);
  }

  ChatConversationModel? conversationFor(String appointmentId) {
    for (final conversation in conversations) {
      if (conversation.appointmentId == appointmentId) {
        return conversation;
      }
    }
    return null;
  }

  void _handleNewMessage(Map<String, dynamic> data) {
    final message = ChatMessageModel.fromJson(data);
    if (message.appointmentId != activeAppointmentId) {
      _upsertConversationPreview(message);
      notifyListeners();
      return;
    }

    if (messages.any((existing) => existing.id == message.id)) {
      return;
    }

    messages = [...messages, message];
    _upsertConversationPreview(message);
    notifyListeners();
  }

  void _handleChatError(Map<String, dynamic> data) {
    final appointmentId = data['appointmentId'] as String?;
    if (appointmentId != null &&
        activeAppointmentId != null &&
        appointmentId != activeAppointmentId) {
      return;
    }

    errorMessage = data['message'] as String? ?? 'Chat error.';
    notifyListeners();
  }

  void _upsertConversationPreview(ChatMessageModel message) {
    final index = conversations.indexWhere(
      (conversation) => conversation.appointmentId == message.appointmentId,
    );

    if (index == -1) {
      return;
    }

    final existing = conversations[index];
    conversations[index] = ChatConversationModel(
      appointmentId: existing.appointmentId,
      scheduledAt: existing.scheduledAt,
      patientId: existing.patientId,
      patientName: existing.patientName,
      lastMessage: message.message,
      lastMessageAt: message.createdAt,
    );
  }
}
