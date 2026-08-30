import 'dart:async';

import 'package:flutter/material.dart';

import '../models/chat_conversation_model.dart';
import '../models/chat_message_model.dart';
import '../services/chat_service.dart';
import '../services/push_notification_service.dart';
import '../services/socket_service.dart';
import 'provider_error_helper.dart';

/// Holds chat conversations, active thread messages, and socket state.
class ChatProvider extends ChangeNotifier {
  ChatProvider({
    required this.chatService,
    required this.socketService,
    required this.pushNotificationService,
  }) {
    socketService.onNewChatMessage = _handleNewMessage;
    socketService.onChatError = _handleChatError;
  }

  final ChatService chatService;
  final SocketService socketService;
  final PushNotificationService pushNotificationService;

  List<ChatConversationModel> conversations = [];
  List<ChatMessageModel> messages = [];
  String? activeAppointmentId;
  String? activePatientId;
  bool isLoading = false;
  String? errorMessage;
  bool isAppResumed = true;

  String? _currentUserId;

  void connectSocket(String userId, String role) {
    _currentUserId = userId;
    socketService.connectChat(userId, role);
  }

  void disconnectSocket() {
    if (activeAppointmentId != null) {
      socketService.leaveChatRoom(activeAppointmentId!);
    }
    socketService.disconnectChat();
    activeAppointmentId = null;
    activePatientId = null;
    _currentUserId = null;
    messages = [];
    conversations = [];
    notifyListeners();
  }

  void setAppResumed(bool value) {
    isAppResumed = value;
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
    activePatientId = conversationFor(appointmentId)?.patientId;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      socketService.joinChatRoom(appointmentId);
      messages = await chatService.getMessages(appointmentId);
      if (activePatientId == null) {
        for (final message in messages) {
          final patientId = message.patientId;
          if (patientId != null && patientId.isNotEmpty) {
            activePatientId = patientId;
            break;
          }
        }
      }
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
    activePatientId = null;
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

  bool _belongsToActiveThread(ChatMessageModel message) {
    if (activePatientId != null &&
        message.patientId != null &&
        message.patientId == activePatientId) {
      return true;
    }
    return activeAppointmentId != null &&
        message.appointmentId == activeAppointmentId;
  }

  void _handleNewMessage(Map<String, dynamic> data) {
    final message = ChatMessageModel.fromJson(data);
    final isOwn =
        _currentUserId != null && message.senderId == _currentUserId;
    final inActiveThread = _belongsToActiveThread(message);

    if (!inActiveThread) {
      _upsertConversationPreview(message);
      notifyListeners();
      if (!isOwn) {
        _alertForIncomingMessage(message, inActiveThread: false);
      }
      return;
    }

    if (messages.any((existing) => existing.id == message.id)) {
      return;
    }

    messages = [...messages, message];
    _upsertConversationPreview(message);
    notifyListeners();
    if (!isOwn) {
      _alertForIncomingMessage(message, inActiveThread: true);
    }
  }

  void _alertForIncomingMessage(
    ChatMessageModel message, {
    required bool inActiveThread,
  }) {
    if (!isAppResumed) {
      return;
    }

    final title = (message.senderName != null && message.senderName!.isNotEmpty)
        ? message.senderName!
        : 'New message';

    unawaited(
      pushNotificationService.showChatAlert(
        title: title,
        body: message.message,
        appointmentId: message.appointmentId,
        soundOnly: inActiveThread,
      ),
    );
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
    final index = conversations.indexWhere((conversation) {
      if (message.patientId != null &&
          conversation.patientId == message.patientId) {
        return true;
      }
      return conversation.appointmentId == message.appointmentId;
    });

    if (index == -1) {
      return;
    }

    final existing = conversations[index];
    conversations[index] = ChatConversationModel(
      appointmentId: existing.appointmentId,
      scheduledAt: existing.scheduledAt,
      patientId: existing.patientId,
      patientName: existing.patientName,
      patientAvatarUrl: existing.patientAvatarUrl,
      lastMessage: message.message,
      lastMessageAt: message.createdAt,
    );
  }
}
