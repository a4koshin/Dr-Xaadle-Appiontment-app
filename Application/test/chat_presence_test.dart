import 'package:dr_xaadle/app/models/chat_conversation_model.dart';
import 'package:dr_xaadle/app/models/chat_message_model.dart';
import 'package:dr_xaadle/app/services/chat_service.dart';
import 'package:dr_xaadle/app/services/push_notification_service.dart';
import 'package:dr_xaadle/app/services/socket_service.dart';
import 'package:dr_xaadle/app/services/token_storage_service.dart';
import 'package:dr_xaadle/app/state/chat_provider.dart';
import 'package:dr_xaadle/app/utils/chat_presence_label.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 8, 31, 15, 0);

  test('formats online and last-seen labels', () {
    expect(formatChatPresence(online: true, lastSeen: now, now: now), 'Online');
    expect(
      formatChatPresence(
        online: false,
        lastSeen: now.subtract(const Duration(minutes: 4)),
        now: now,
      ),
      'Last seen recently',
    );
    expect(
      formatChatPresence(
        online: false,
        lastSeen: DateTime(2026, 8, 31, 10, 30),
        now: now,
      ),
      'Last seen today at 10:30 AM',
    );
    expect(
      formatChatPresence(online: false, lastSeen: null, now: now),
      'Offline',
    );
  });

  test('uses role-specific typing copy', () {
    expect(typingLabelForRole('DOCTOR'), 'Doctor is typing...');
    expect(typingLabelForRole('PATIENT'), 'Patient is typing...');
  });

  test('parses presence fields on a conversation', () {
    final conversation = ChatConversationModel.fromJson({
      'appointmentId': 'appt-1',
      'scheduledAt': '2026-08-31T10:00:00.000Z',
      'patientId': 'patient-1',
      'patientName': 'Amina',
      'unreadCount': 2,
      'peerUserId': 'patient-1',
      'peerOnline': true,
      'peerLastSeen': '2026-08-31T08:00:00.000Z',
    });

    expect(conversation.peerOnline, isTrue);
    expect(conversation.peerUserId, 'patient-1');
    expect(conversation.peerLastSeen, isNotNull);
  });

  group('ChatProvider presence, receipts and unread', () {
    late FakeChatService chatService;
    late FakeSocketService socketService;
    late ChatProvider provider;

    setUp(() {
      chatService = FakeChatService();
      socketService = FakeSocketService();
      provider = ChatProvider(
        chatService: chatService,
        socketService: socketService,
        pushNotificationService: FakePush(),
        tokenStorage: FakeTokens(),
      );
      provider.connectSocket('doctor-1', 'DOCTOR');
    });

    tearDown(() {
      provider.disconnectSocket();
    });

    test('zeros unread for the opened conversation only', () async {
      chatService.conversations = [
        _conversation(
          appointmentId: 'appt-1',
          patientId: 'patient-1',
          unread: 3,
        ),
        _conversation(
          appointmentId: 'appt-2',
          patientId: 'patient-2',
          unread: 1,
        ),
      ];
      chatService.thread = [];

      await provider.loadConversations();
      expect(provider.totalUnreadCount, 4);

      await provider.openConversation('appt-1');

      expect(provider.conversationFor('appt-1')?.unreadCount, 0);
      expect(provider.conversationFor('appt-2')?.unreadCount, 1);
      expect(socketService.markReads, contains('appt-1'));
    });

    test('keeps unread independent across conversations', () {
      provider.conversations = [
        _conversation(
          appointmentId: 'appt-1',
          patientId: 'patient-1',
          unread: 2,
        ),
        _conversation(
          appointmentId: 'appt-2',
          patientId: 'patient-2',
          unread: 0,
        ),
      ];

      socketService.onNewChatMessage!({
        'id': 'msg-a',
        'appointmentId': 'appt-2',
        'conversationId': 'patient-2',
        'patientId': 'patient-2',
        'senderId': 'patient-2',
        'receiverId': 'doctor-1',
        'message': 'Hello',
        'createdAt': '2026-08-31T10:00:00.000Z',
        'deliveryStatus': 'sent',
      });

      expect(provider.conversationFor('appt-1')?.unreadCount, 2);
      expect(provider.conversationFor('appt-2')?.unreadCount, 1);
      expect(socketService.deliveredAcks, [
        ['msg-a'],
      ]);
    });

    test('updates delivered then read on the sender UI', () async {
      chatService.conversations = [
        _conversation(
          appointmentId: 'appt-1',
          patientId: 'patient-1',
          peerUserId: 'patient-1',
        ),
      ];
      chatService.thread = [
        ChatMessageModel(
          id: 'msg-1',
          appointmentId: 'appt-1',
          conversationId: 'patient-1',
          senderId: 'doctor-1',
          receiverId: 'patient-1',
          message: 'Hello',
          createdAt: DateTime.utc(2026, 8, 31, 10),
          clientMessageId: 'client-1',
          deliveryStatus: ChatDeliveryStatus.sent,
        ),
      ];

      await provider.loadConversations();
      await provider.openConversation('appt-1');

      socketService.onChatMessageDelivered!({
        'messageId': 'msg-1',
        'clientMessageId': 'client-1',
        'deliveredAt': '2026-08-31T10:00:01.000Z',
      });
      expect(
        provider.messages.single.deliveryStatus,
        ChatDeliveryStatus.delivered,
      );

      socketService.onChatMessageRead!({
        'messageIds': ['msg-1'],
        'readerId': 'patient-1',
      });
      expect(provider.messages.single.deliveryStatus, ChatDeliveryStatus.read);
      expect(provider.messages.single.isRead, isTrue);
    });

    test('applies online, last seen and typing for the active peer', () async {
      chatService.conversations = [
        _conversation(
          appointmentId: 'appt-1',
          patientId: 'patient-1',
          peerUserId: 'patient-1',
          peerOnline: false,
        ),
      ];
      chatService.thread = [];
      await provider.loadConversations();
      await provider.openConversation('appt-1');

      socketService.onChatPresence!({
        'userId': 'patient-1',
        'online': true,
        'lastSeen': null,
      });
      expect(provider.peerOnline, isTrue);

      socketService.onChatPresence!({
        'userId': 'patient-1',
        'online': false,
        'lastSeen': '2026-08-31T10:30:00.000Z',
      });
      expect(provider.peerOnline, isFalse);
      expect(provider.peerLastSeen, isNotNull);

      socketService.onChatTyping!({
        'conversationId': 'patient-1',
        'userId': 'patient-1',
        'role': 'PATIENT',
        'typing': true,
      });
      expect(provider.isPeerTyping, isTrue);
      expect(typingLabelForRole(provider.typingRole), 'Patient is typing...');

      socketService.onChatTyping!({
        'conversationId': 'patient-1',
        'userId': 'patient-1',
        'role': 'PATIENT',
        'typing': false,
      });
      expect(provider.isPeerTyping, isFalse);
    });

    testWidgets('throttles typing start and debounce-stops', (tester) async {
      provider.conversations = [
        _conversation(appointmentId: 'appt-1', patientId: 'patient-1'),
      ];
      provider.activeAppointmentId = 'appt-1';
      provider.activePatientId = 'patient-1';

      provider.onComposerChanged('H');
      provider.onComposerChanged('Hi');
      expect(socketService.typingStarts, ['appt-1']);

      await tester.pump(const Duration(seconds: 2));
      expect(socketService.typingStops, ['appt-1']);
    });

    test('syncs missed messages and acks delivered after reconnect', () async {
      chatService.conversations = [
        _conversation(
          appointmentId: 'appt-1',
          patientId: 'patient-1',
          unread: 1,
        ),
      ];
      chatService.thread = [
        ChatMessageModel(
          id: 'msg-old',
          appointmentId: 'appt-1',
          conversationId: 'patient-1',
          senderId: 'patient-1',
          receiverId: 'doctor-1',
          message: 'Before',
          createdAt: DateTime.utc(2026, 8, 31, 10),
          deliveryStatus: ChatDeliveryStatus.sent,
        ),
      ];
      await provider.loadConversations();
      await provider.openConversation('appt-1');

      chatService.thread = [
        ChatMessageModel(
          id: 'msg-missed',
          appointmentId: 'appt-1',
          conversationId: 'patient-1',
          patientId: 'patient-1',
          senderId: 'patient-1',
          receiverId: 'doctor-1',
          message: 'While offline',
          createdAt: DateTime.utc(2026, 8, 31, 10, 1),
          deliveryStatus: ChatDeliveryStatus.sent,
        ),
      ];

      socketService.onChatDisconnected!();
      expect(provider.isPeerTyping, isFalse);
      expect(provider.isReconnecting, isTrue);

      socketService.onChatConnected!();
      await Future<void>.delayed(Duration.zero);

      expect(provider.messages.map((item) => item.id), contains('msg-missed'));
      expect(provider.conversationFor('appt-1')?.unreadCount, 0);
      expect(socketService.deliveredAcks.last, ['msg-missed']);
    });
  });
}

ChatConversationModel _conversation({
  required String appointmentId,
  required String patientId,
  int unread = 0,
  String? peerUserId,
  bool peerOnline = false,
}) {
  return ChatConversationModel(
    appointmentId: appointmentId,
    scheduledAt: DateTime.utc(2026, 8, 31, 9),
    patientId: patientId,
    patientName: patientId,
    unreadCount: unread,
    peerUserId: peerUserId ?? patientId,
    peerOnline: peerOnline,
  );
}

class FakeChatService extends Fake implements ChatService {
  List<ChatConversationModel> conversations = [];
  List<ChatMessageModel> thread = [];

  @override
  Future<List<ChatConversationModel>> getConversations() async {
    return conversations;
  }

  @override
  Future<List<ChatMessageModel>> getMessages(
    String appointmentId, {
    DateTime? since,
  }) async {
    return thread;
  }
}

class FakeSocketService extends SocketService {
  final List<List<String>> deliveredAcks = [];
  final List<String> typingStarts = [];
  final List<String> typingStops = [];
  final List<String> markReads = [];
  bool connected = false;

  @override
  bool get isChatConnected => connected;

  @override
  Future<void> connectChat(String userId, String role) async {
    connected = true;
    onChatConnected?.call();
  }

  @override
  void disconnectChat() {
    connected = false;
  }

  @override
  void joinChatRoom(String appointmentId) {}

  @override
  void leaveChatRoom(String appointmentId) {}

  @override
  void markChatRead(String appointmentId) {
    markReads.add(appointmentId);
  }

  @override
  void ackChatDelivered(List<String> messageIds) {
    if (messageIds.isEmpty) {
      return;
    }
    deliveredAcks.add(messageIds);
  }

  @override
  void emitTypingStart(String appointmentId) {
    typingStarts.add(appointmentId);
  }

  @override
  void emitTypingStop(String appointmentId) {
    typingStops.add(appointmentId);
  }

  @override
  void sendChatMessage({
    required String appointmentId,
    required String message,
    required String clientMessageId,
    String messageType = 'text',
  }) {}
}

class FakePush extends Fake implements PushNotificationService {
  @override
  bool firebaseReady = false;

  @override
  Future<void> showChatAlert({
    required String title,
    required String body,
    required String appointmentId,
    String? conversationId,
    String? messageId,
    String? senderId,
    bool soundOnly = false,
  }) async {}
}

class FakeTokens extends Fake implements TokenStorageService {
  @override
  Future<String?> getAccessToken() async => 'token';
}
