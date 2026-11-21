import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/chat_conversation_model.dart';
import '../models/chat_message_model.dart';
import '../models/incoming_chat_banner.dart';
import '../services/chat_alert_sound.dart';
import '../services/chat_service.dart';
import '../services/push_notification_service.dart';
import '../services/socket_service.dart';
import '../services/token_storage_service.dart';
import 'provider_error_helper.dart';

/// Holds chat conversations, active thread messages, and socket state.
class ChatProvider extends ChangeNotifier {
  ChatProvider({
    required this.chatService,
    required this.socketService,
    required this.pushNotificationService,
    required this.tokenStorage,
    ChatAlertSound? chatAlertSound,
  }) : chatAlertSound = chatAlertSound ?? ChatAlertSound() {
    socketService.tokenProvider = tokenStorage.getAccessToken;
    socketService.onNewChatMessage = _handleNewMessage;
    socketService.onChatError = _handleChatError;
    socketService.onChatMessageAck = _handleMessageAck;
    socketService.onChatMessageDelivered = _handleMessageDelivered;
    socketService.onChatMessageRead = _handleMessageRead;
    socketService.onChatPresence = _handlePresence;
    socketService.onChatTyping = _handleTyping;
    socketService.onChatConnected = _handleSocketConnected;
    socketService.onChatDisconnected = _handleSocketDisconnected;
  }

  final ChatService chatService;
  final SocketService socketService;
  final PushNotificationService pushNotificationService;
  final TokenStorageService tokenStorage;
  final ChatAlertSound chatAlertSound;

  List<ChatConversationModel> conversations = [];
  List<ChatMessageModel> messages = [];
  String? activeAppointmentId;
  String? activePatientId;
  bool isLoading = false;
  String? errorMessage;
  bool isAppResumed = true;
  bool isSocketConnected = false;
  bool isReconnecting = false;
  bool peerOnline = false;
  DateTime? peerLastSeen;
  bool isPeerTyping = false;
  String? typingRole;
  String? peerUserId;

  void clearError() {
    if (errorMessage == null) {
      return;
    }
    errorMessage = null;
    notifyListeners();
  }

  String? _currentUserId;
  IncomingChatBanner? incomingBanner;
  final Map<String, Timer> _sendTimeouts = {};
  Timer? _typingStopTimer;
  Timer? _bannerTimer;
  DateTime? _lastBannerSoundAt;
  final List<String> _processedIncomingIds = [];
  DateTime? _lastTypingStart;
  bool _sentTyping = false;

  int get totalUnreadCount {
    var total = 0;
    for (final conversation in conversations) {
      total += conversation.unreadCount;
    }
    return total;
  }

  void connectSocket(String userId, String role) {
    _currentUserId = userId;
    isReconnecting = !isSocketConnected;
    notifyListeners();
    unawaited(socketService.connectChat(userId, role));
  }

  void disconnectSocket() {
    if (activeAppointmentId != null) {
      socketService.leaveChatRoom(activeAppointmentId!);
    }
    _cancelSendTimeouts();
    _stopTyping(force: true);
    socketService.disconnectChat();
    clearLocalState(notify: false);
    _currentUserId = null;
    isSocketConnected = false;
    isReconnecting = false;
    notifyListeners();
  }

  /// Clears conversation/message caches without touching the socket connection.
  void clearLocalState({bool notify = true}) {
    activeAppointmentId = null;
    activePatientId = null;
    peerUserId = null;
    peerOnline = false;
    peerLastSeen = null;
    isPeerTyping = false;
    typingRole = null;
    messages = [];
    conversations = [];
    incomingBanner = null;
    errorMessage = null;
    isLoading = false;
    _bannerTimer?.cancel();
    _bannerTimer = null;
    _processedIncomingIds.clear();
    _cancelSendTimeouts();
    if (notify) {
      notifyListeners();
    }
  }

  void removeConversation(String appointmentId, {bool notify = true}) {
    conversations = [
      for (final conversation in conversations)
        if (conversation.appointmentId != appointmentId) conversation,
    ];
    if (activeAppointmentId == appointmentId) {
      activeAppointmentId = null;
      activePatientId = null;
      peerUserId = null;
      messages = [];
    }
    if (notify) {
      notifyListeners();
    }
  }

  void dismissIncomingBanner() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
    if (incomingBanner == null) {
      return;
    }
    incomingBanner = null;
    notifyListeners();
  }

  void setAppResumed(bool value) {
    isAppResumed = value;
    if (value && activeAppointmentId != null) {
      socketService.markChatRead(activeAppointmentId!);
    }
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
      errorMessage = getProviderErrorRaw(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> openConversation(String appointmentId) async {
    if (activeAppointmentId != null && activeAppointmentId != appointmentId) {
      socketService.leaveChatRoom(activeAppointmentId!);
    }

    activeAppointmentId = appointmentId;
    final conversation = conversationFor(appointmentId);
    activePatientId = conversation?.patientId;
    peerUserId = conversation?.peerUserId;
    peerOnline = conversation?.peerOnline ?? false;
    peerLastSeen = conversation?.peerLastSeen;
    isPeerTyping = false;
    typingRole = null;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      socketService.joinChatRoom(appointmentId);
      messages = await chatService.getMessages(appointmentId);
      if (activePatientId == null) {
        for (final message in messages) {
          final patientId = message.patientId ?? message.conversationId;
          if (patientId != null && patientId.isNotEmpty) {
            activePatientId = patientId;
            break;
          }
        }
      }
      socketService.markChatRead(appointmentId);
      _clearUnreadForAppointment(appointmentId);
      if (incomingBanner?.appointmentId == appointmentId) {
        dismissIncomingBanner();
      }
      _ackIncomingDelivered(messages);
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      final raw = getProviderErrorRaw(error).toLowerCase();
      final missing =
          raw.contains('not found') ||
          raw.contains('not available') ||
          raw.contains('access denied');
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      messages = [];
      if (missing) {
        removeConversation(appointmentId, notify: false);
      }
      notifyListeners();
      return false;
    }
  }

  void closeConversation() {
    _stopTyping(force: true);
    if (activeAppointmentId != null) {
      socketService.leaveChatRoom(activeAppointmentId!);
    }
    activeAppointmentId = null;
    activePatientId = null;
    peerUserId = null;
    isPeerTyping = false;
    typingRole = null;
    messages = [];
    notifyListeners();
  }

  void onComposerChanged(String text) {
    final appointmentId = activeAppointmentId;
    if (appointmentId == null) {
      return;
    }
    if (text.trim().isEmpty) {
      _stopTyping();
      return;
    }

    final now = DateTime.now();
    if (!_sentTyping ||
        _lastTypingStart == null ||
        now.difference(_lastTypingStart!) >= const Duration(seconds: 2)) {
      socketService.emitTypingStart(appointmentId);
      _sentTyping = true;
      _lastTypingStart = now;
    }

    _typingStopTimer?.cancel();
    _typingStopTimer = Timer(const Duration(seconds: 2), _stopTyping);
  }

  void sendMessage(String text) {
    final appointmentId = activeAppointmentId;
    final senderId = _currentUserId;
    final trimmed = text.trim();
    if (appointmentId == null || senderId == null || trimmed.isEmpty) {
      return;
    }

    _stopTyping();

    final clientMessageId = _newClientMessageId();
    final optimistic = ChatMessageModel(
      id: 'local-$clientMessageId',
      appointmentId: appointmentId,
      conversationId: activePatientId,
      senderId: senderId,
      receiverId: null,
      message: trimmed,
      createdAt: DateTime.now(),
      patientId: activePatientId,
      clientMessageId: clientMessageId,
      deliveryStatus: ChatDeliveryStatus.sending,
    );
    messages = [...messages, optimistic];
    _upsertConversationPreview(optimistic);
    notifyListeners();
    _armSendTimeout(clientMessageId);

    if (socketService.isChatConnected) {
      socketService.sendChatMessage(
        appointmentId: appointmentId,
        message: trimmed,
        clientMessageId: clientMessageId,
      );
      return;
    }

    unawaited(_sendViaRest(optimistic));
  }

  void retryMessage(String clientMessageId) {
    ChatMessageModel? pending;
    for (final message in messages) {
      if (message.clientMessageId == clientMessageId) {
        pending = message;
        break;
      }
    }
    if (pending == null ||
        pending.deliveryStatus != ChatDeliveryStatus.failed) {
      return;
    }

    _replaceMessage(
      clientMessageId,
      pending.copyWith(deliveryStatus: ChatDeliveryStatus.sending),
    );
    _armSendTimeout(clientMessageId);

    if (socketService.isChatConnected) {
      socketService.sendChatMessage(
        appointmentId: pending.appointmentId,
        message: pending.message,
        clientMessageId: clientMessageId,
      );
      return;
    }

    unawaited(_sendViaRest(pending));
  }

  ChatConversationModel? conversationFor(String appointmentId) {
    for (final conversation in conversations) {
      if (conversation.appointmentId == appointmentId) {
        return conversation;
      }
    }
    return null;
  }

  Future<void> syncMissedMessages() async {
    final appointmentId = activeAppointmentId;
    if (appointmentId == null) {
      return;
    }

    DateTime? since;
    for (final message in messages) {
      if (message.deliveryStatus == ChatDeliveryStatus.sending ||
          message.deliveryStatus == ChatDeliveryStatus.failed) {
        continue;
      }
      if (since == null || message.createdAt.isAfter(since)) {
        since = message.createdAt;
      }
    }

    try {
      final incoming = await chatService.getMessages(
        appointmentId,
        since: since,
      );
      var changed = false;
      for (final message in incoming) {
        if (_upsertIncomingMessage(message)) {
          changed = true;
        }
      }
      if (changed) {
        notifyListeners();
      }
      socketService.markChatRead(appointmentId);
      _ackIncomingDelivered(incoming);
      _clearUnreadForAppointment(appointmentId);
    } catch (error) {
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
    }
  }

  bool _belongsToActiveThread(ChatMessageModel message) {
    if (activePatientId != null) {
      final conversationId = message.conversationId ?? message.patientId;
      if (conversationId != null && conversationId == activePatientId) {
        return true;
      }
    }
    return activeAppointmentId != null &&
        message.appointmentId == activeAppointmentId;
  }

  void _handleNewMessage(Map<String, dynamic> data) {
    try {
      final message = ChatMessageModel.fromJson(data);
      final isOwn =
          _currentUserId != null && message.senderId == _currentUserId;
      final inActiveThread = _belongsToActiveThread(message);

      if (!isOwn && !_markIncomingProcessed(message.id)) {
        return;
      }

      if (!inActiveThread) {
        _upsertConversationPreview(message, unreadDelta: isOwn ? 0 : 1);
        notifyListeners();
        if (!isOwn) {
          _alertForIncomingMessage(message, inActiveThread: false);
          socketService.ackChatDelivered([message.id]);
        }
        return;
      }

      _upsertIncomingMessage(message);
      _upsertConversationPreview(message, unreadDelta: 0);
      notifyListeners();
      if (!isOwn) {
        socketService.ackChatDelivered([message.id]);
        _alertForIncomingMessage(message, inActiveThread: true);
        final appointmentId = activeAppointmentId;
        if (appointmentId != null) {
          socketService.markChatRead(appointmentId);
          _clearUnreadForAppointment(appointmentId);
          notifyListeners();
        }
      }
    } catch (error, stack) {
      debugPrint('Chat new-message handling failed: $error\n$stack');
    }
  }

  void _handleMessageAck(Map<String, dynamic> data) {
    final clientMessageId = data['clientMessageId'] as String?;
    final ok = data['ok'] == true;
    if (clientMessageId == null) {
      return;
    }

    _cancelSendTimeout(clientMessageId);

    if (!ok) {
      _markFailed(clientMessageId, data['message'] as String?);
      return;
    }

    final payload = data['message'];
    if (payload is! Map) {
      return;
    }
    final confirmed = ChatMessageModel.fromJson(
      Map<String, dynamic>.from(payload),
    );
    _replaceMessage(clientMessageId, confirmed);
    _upsertConversationPreview(confirmed);
    notifyListeners();
  }

  void _handleMessageDelivered(Map<String, dynamic> data) {
    final messageId = data['messageId'] as String?;
    final clientMessageId = data['clientMessageId'] as String?;
    final deliveredAt = parseOptionalDate(data['deliveredAt']);
    var changed = false;
    messages = [
      for (final message in messages)
        if (message.id == messageId ||
            (clientMessageId != null &&
                message.clientMessageId == clientMessageId))
          _deliveredCopy(message, deliveredAt, () => changed = true)
        else
          message,
    ];
    if (changed) {
      notifyListeners();
    }
  }

  ChatMessageModel _deliveredCopy(
    ChatMessageModel message,
    DateTime? deliveredAt,
    VoidCallback markChanged,
  ) {
    markChanged();
    return message.copyWith(
      deliveryStatus: message.deliveryStatus == ChatDeliveryStatus.read
          ? ChatDeliveryStatus.read
          : ChatDeliveryStatus.delivered,
      deliveredAt: deliveredAt ?? DateTime.now(),
    );
  }

  void _handleMessageRead(Map<String, dynamic> data) {
    final ids = data['messageIds'];
    if (ids is! List) {
      return;
    }
    final idSet = ids.map((id) => id.toString()).toSet();
    var changed = false;
    messages = [
      for (final message in messages)
        if (idSet.contains(message.id))
          _readCopy(message, () => changed = true)
        else
          message,
    ];
    if (changed) {
      notifyListeners();
    }
  }

  ChatMessageModel _readCopy(
    ChatMessageModel message,
    VoidCallback markChanged,
  ) {
    markChanged();
    return message.copyWith(
      deliveryStatus: ChatDeliveryStatus.read,
      isRead: true,
      readAt: DateTime.now(),
    );
  }

  void _handleSocketConnected() {
    isSocketConnected = true;
    isReconnecting = false;
    notifyListeners();
    unawaited(syncMissedMessages());
  }

  void _handleSocketDisconnected() {
    isSocketConnected = false;
    isReconnecting = _currentUserId != null;
    isPeerTyping = false;
    notifyListeners();
  }

  void _handlePresence(Map<String, dynamic> data) {
    final userId = data['userId'] as String?;
    if (userId == null) {
      return;
    }
    final online = data['online'] == true;
    final lastSeen = parseOptionalDate(data['lastSeen']);

    if (peerUserId == userId ||
        (peerUserId == null &&
            activePatientId != null &&
            userId == activePatientId)) {
      peerUserId = userId;
      peerOnline = online;
      if (!online) {
        peerLastSeen = lastSeen ?? DateTime.now();
      }
    }

    conversations = [
      for (final conversation in conversations)
        if (conversation.peerUserId == userId)
          conversation.copyWith(
            peerOnline: online,
            peerLastSeen: online
                ? conversation.peerLastSeen
                : lastSeen ?? conversation.peerLastSeen,
          )
        else
          conversation,
    ];
    notifyListeners();
  }

  void _handleTyping(Map<String, dynamic> data) {
    final conversationId = data['conversationId'] as String?;
    if (activePatientId == null || conversationId != activePatientId) {
      return;
    }
    if (data['userId'] == _currentUserId) {
      return;
    }
    isPeerTyping = data['typing'] == true;
    typingRole = data['role'] as String?;
    notifyListeners();
  }

  void _stopTyping({bool force = false}) {
    _typingStopTimer?.cancel();
    _typingStopTimer = null;
    if (!_sentTyping && !force) {
      return;
    }
    _sentTyping = false;
    _lastTypingStart = null;
    final appointmentId = activeAppointmentId;
    if (appointmentId != null) {
      socketService.emitTypingStop(appointmentId);
    }
  }

  void _ackIncomingDelivered(List<ChatMessageModel> incoming) {
    final ids = [
      for (final message in incoming)
        if (_currentUserId != null &&
            message.senderId != _currentUserId &&
            !message.id.startsWith('local-'))
          message.id,
    ];
    if (ids.isEmpty) {
      return;
    }
    socketService.ackChatDelivered(ids);
  }

  void _alertForIncomingMessage(
    ChatMessageModel message, {
    required bool inActiveThread,
  }) {
    if (inActiveThread) {
      return;
    }

    final patientId = message.patientId ?? message.conversationId;
    final fromDoctor = patientId != null && message.senderId != patientId;

    // App backgrounded/locked: always surface a local notification from the
    // realtime socket. Do not rely on FCM alone (tokens/viewing flags fail often).
    if (!isAppResumed) {
      unawaited(
        pushNotificationService.showChatAlert(
          title: safeChatNotificationTitle(
            fromDoctor: fromDoctor,
            senderName: message.senderName,
          ),
          body: safeChatNotificationBody,
          appointmentId: message.appointmentId,
          conversationId: message.conversationId ?? message.patientId,
          messageId: message.id,
          senderId: message.senderId,
        ),
      );
      return;
    }

    final conversation = conversationFor(message.appointmentId);
    incomingBanner = IncomingChatBanner(
      messageId: message.id,
      appointmentId: message.appointmentId,
      senderName: incomingChatBannerSenderName(
        fromDoctor: fromDoctor,
        senderName: message.senderName,
        conversationPatientName: conversation?.patientName,
      ),
      preview: incomingChatBannerPreview(message.message),
    );
    notifyListeners();
    _armBannerDismiss();
    _playBannerSound();
  }

  bool _markIncomingProcessed(String messageId) {
    if (_processedIncomingIds.contains(messageId)) {
      return false;
    }
    _processedIncomingIds.add(messageId);
    if (_processedIncomingIds.length > 300) {
      _processedIncomingIds.removeRange(0, 100);
    }
    return true;
  }

  void _armBannerDismiss() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 4), dismissIncomingBanner);
  }

  void _playBannerSound() {
    final now = DateTime.now();
    if (_lastBannerSoundAt != null &&
        now.difference(_lastBannerSoundAt!) <
            const Duration(milliseconds: 800)) {
      return;
    }
    _lastBannerSoundAt = now;
    unawaited(chatAlertSound.play());
  }

  void _handleChatError(Map<String, dynamic> data) {
    final appointmentId = data['appointmentId'] as String?;
    if (appointmentId != null &&
        activeAppointmentId != null &&
        appointmentId != activeAppointmentId) {
      return;
    }

    final clientMessageId = data['clientMessageId'] as String?;
    if (clientMessageId != null) {
      _markFailed(clientMessageId, data['message'] as String?);
      return;
    }

    errorMessage = data['message'] as String? ?? 'Chat error.';
    notifyListeners();
  }

  bool _upsertIncomingMessage(ChatMessageModel message) {
    final index = messages.indexWhere((existing) {
      if (existing.id == message.id) {
        return true;
      }
      return message.clientMessageId != null &&
          existing.clientMessageId == message.clientMessageId;
    });
    if (index == -1) {
      messages = [...messages, message];
      _sortMessages();
      return true;
    }
    if (messages[index].id == message.id &&
        messages[index].deliveryStatus == message.deliveryStatus) {
      return false;
    }
    final next = [...messages];
    next[index] = message;
    messages = next;
    _sortMessages();
    return true;
  }

  void _sortMessages() {
    messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  void _replaceMessage(String clientMessageId, ChatMessageModel next) {
    messages = [
      for (final message in messages)
        if (message.clientMessageId == clientMessageId) next else message,
    ];
  }

  void _markFailed(String clientMessageId, String? reason) {
    ChatMessageModel? pending;
    for (final message in messages) {
      if (message.clientMessageId == clientMessageId) {
        pending = message;
        break;
      }
    }
    if (pending == null) {
      errorMessage = reason ?? 'Could not send message.';
      notifyListeners();
      return;
    }
    _replaceMessage(
      clientMessageId,
      pending.copyWith(deliveryStatus: ChatDeliveryStatus.failed),
    );
    errorMessage = reason;
    notifyListeners();
  }

  Future<void> _sendViaRest(ChatMessageModel pending) async {
    final clientMessageId = pending.clientMessageId;
    if (clientMessageId == null) {
      return;
    }
    try {
      final saved = await chatService.sendMessage(
        appointmentId: pending.appointmentId,
        message: pending.message,
        clientMessageId: clientMessageId,
      );
      _cancelSendTimeout(clientMessageId);
      _replaceMessage(clientMessageId, saved);
      _upsertConversationPreview(saved);
      notifyListeners();
    } catch (error) {
      _cancelSendTimeout(clientMessageId);
      _markFailed(clientMessageId, getProviderErrorMessage(error));
    }
  }

  void _armSendTimeout(String clientMessageId) {
    _cancelSendTimeout(clientMessageId);
    _sendTimeouts[clientMessageId] = Timer(const Duration(seconds: 15), () {
      _markFailed(clientMessageId, 'Message timed out. Tap to retry.');
    });
  }

  void _cancelSendTimeout(String clientMessageId) {
    _sendTimeouts.remove(clientMessageId)?.cancel();
  }

  void _cancelSendTimeouts() {
    for (final timer in _sendTimeouts.values) {
      timer.cancel();
    }
    _sendTimeouts.clear();
  }

  void _upsertConversationPreview(
    ChatMessageModel message, {
    int unreadDelta = 0,
  }) {
    final index = conversations.indexWhere((conversation) {
      if (message.patientId != null &&
          conversation.patientId == message.patientId) {
        return true;
      }
      if (message.conversationId != null &&
          conversation.patientId == message.conversationId) {
        return true;
      }
      return conversation.appointmentId == message.appointmentId;
    });

    if (index == -1) {
      if (unreadDelta <= 0) {
        return;
      }
      final patientId =
          message.patientId ?? message.conversationId ?? message.senderId;
      conversations = [
        ChatConversationModel(
          appointmentId: message.appointmentId,
          scheduledAt: message.createdAt,
          patientId: patientId,
          patientName: message.senderName?.trim().isNotEmpty == true
              ? message.senderName!.trim()
              : 'Chat',
          lastMessage: message.message,
          lastMessageAt: message.createdAt,
          unreadCount: unreadDelta,
          peerUserId: message.senderId,
        ),
        ...conversations,
      ];
      return;
    }

    final existing = conversations[index];
    final nextUnread = unreadDelta < 0 ? 0 : existing.unreadCount + unreadDelta;
    conversations[index] = existing.copyWith(
      lastMessage: message.message,
      lastMessageAt: message.createdAt,
      unreadCount: nextUnread,
    );
  }

  void _clearUnreadForAppointment(String appointmentId) {
    final conversation = conversationFor(appointmentId);
    if (conversation == null || conversation.unreadCount == 0) {
      return;
    }
    final index = conversations.indexWhere(
      (item) =>
          item.appointmentId == appointmentId ||
          item.patientId == conversation.patientId,
    );
    if (index == -1) {
      return;
    }
    conversations[index] = conversations[index].copyWith(unreadCount: 0);
  }

  String _newClientMessageId() {
    final random = Random.secure().nextInt(1 << 30);
    return '${DateTime.now().toUtc().microsecondsSinceEpoch}-$random';
  }
}

DateTime? parseOptionalDate(dynamic value) {
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value)?.toLocal();
  }
  return null;
}
