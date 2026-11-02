import 'package:dr_xaadle/app/models/chat_conversation_model.dart';
import 'package:dr_xaadle/app/models/chat_message_model.dart';
import 'package:dr_xaadle/app/models/incoming_chat_banner.dart';
import 'package:dr_xaadle/app/services/chat_alert_sound.dart';
import 'package:dr_xaadle/app/services/chat_service.dart';
import 'package:dr_xaadle/app/services/push_notification_service.dart';
import 'package:dr_xaadle/app/services/socket_service.dart';
import 'package:dr_xaadle/app/services/token_storage_service.dart';
import 'package:dr_xaadle/app/state/chat_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('incoming chat banner copy', () {
    test('uses New message title, sender name, and truncated preview', () {
      expect(incomingChatBannerTitle, 'New message');
      expect(
        incomingChatBannerSenderName(
          fromDoctor: false,
          senderName: 'Amina Ali',
        ),
        'Amina Ali',
      );
      expect(
        incomingChatBannerSenderName(fromDoctor: true, senderName: null),
        'Dr Xaadle',
      );
      expect(incomingChatBannerPreview('Hello Doctor'), 'Hello Doctor');
      expect(incomingChatBannerPreview('x' * 90).endsWith('…'), isTrue);
    });
  });

  group('ChatProvider in-app notification', () {
    late FakeChatService chatService;
    late FakeSocketService socketService;
    late FakeChatAlertSound alertSound;
    late FakePushAlert push;
    late ChatProvider provider;

    setUp(() {
      chatService = FakeChatService();
      socketService = FakeSocketService();
      alertSound = FakeChatAlertSound();
      push = FakePushAlert();
      provider = ChatProvider(
        chatService: chatService,
        socketService: socketService,
        pushNotificationService: push,
        tokenStorage: FakeTokens(),
        chatAlertSound: alertSound,
      );
      provider.connectSocket('doctor-1', 'DOCTOR');
      provider.isAppResumed = true;
    });

    tearDown(() {
      provider.disconnectSocket();
    });

    test('same open conversation does not banner, sound, or unread', () async {
      chatService.conversations = [
        _conversation(appointmentId: 'appt-1', patientId: 'patient-1'),
      ];
      chatService.thread = [];
      await provider.loadConversations();
      await provider.openConversation('appt-1');

      socketService.onNewChatMessage!({
        'id': 'msg-1',
        'appointmentId': 'appt-1',
        'conversationId': 'patient-1',
        'patientId': 'patient-1',
        'senderId': 'patient-1',
        'senderName': 'Amina',
        'receiverId': 'doctor-1',
        'message': 'Hello Doctor',
        'createdAt': '2026-08-31T10:00:00.000Z',
        'deliveryStatus': 'sent',
      });

      expect(provider.messages.single.id, 'msg-1');
      expect(provider.incomingBanner, isNull);
      expect(alertSound.playCount, 0);
      expect(provider.conversationFor('appt-1')?.unreadCount, 0);
      expect(socketService.markReads, contains('appt-1'));
    });

    test('home screen shows banner, sound, and unread', () {
      provider.conversations = [
        _conversation(appointmentId: 'appt-1', patientId: 'patient-1'),
      ];

      socketService.onNewChatMessage!({
        'id': 'msg-home',
        'appointmentId': 'appt-1',
        'conversationId': 'patient-1',
        'patientId': 'patient-1',
        'senderId': 'patient-1',
        'senderName': 'Amina',
        'receiverId': 'doctor-1',
        'message': 'Hello Doctor',
        'createdAt': '2026-08-31T10:00:00.000Z',
        'deliveryStatus': 'sent',
      });

      expect(provider.incomingBanner?.senderName, 'Amina');
      expect(provider.incomingBanner?.preview, 'Hello Doctor');
      expect(provider.conversationFor('appt-1')?.unreadCount, 1);
      expect(provider.totalUnreadCount, 1);
      expect(alertSound.playCount, 1);
      expect(push.alerts, isEmpty);
    });

    test('other conversation stays open and still banners', () async {
      chatService.conversations = [
        _conversation(appointmentId: 'appt-a', patientId: 'patient-a'),
        _conversation(appointmentId: 'appt-b', patientId: 'patient-b'),
      ];
      chatService.thread = [];
      await provider.loadConversations();
      await provider.openConversation('appt-a');

      socketService.onNewChatMessage!({
        'id': 'msg-b',
        'appointmentId': 'appt-b',
        'conversationId': 'patient-b',
        'patientId': 'patient-b',
        'senderId': 'patient-b',
        'senderName': 'Hodan',
        'receiverId': 'doctor-1',
        'message': 'Are you free?',
        'createdAt': '2026-08-31T10:00:00.000Z',
        'deliveryStatus': 'sent',
      });

      expect(provider.activeAppointmentId, 'appt-a');
      expect(provider.messages, isEmpty);
      expect(provider.incomingBanner?.appointmentId, 'appt-b');
      expect(provider.conversationFor('appt-a')?.unreadCount, 0);
      expect(provider.conversationFor('appt-b')?.unreadCount, 1);
      expect(alertSound.playCount, 1);
    });

    test(
      'duplicate socket payload does not duplicate unread, banner, or sound',
      () {
        provider.conversations = [
          _conversation(appointmentId: 'appt-1', patientId: 'patient-1'),
        ];
        final payload = {
          'id': 'msg-dup',
          'appointmentId': 'appt-1',
          'conversationId': 'patient-1',
          'patientId': 'patient-1',
          'senderId': 'patient-1',
          'senderName': 'Amina',
          'receiverId': 'doctor-1',
          'message': 'Hello Doctor',
          'createdAt': '2026-08-31T10:00:00.000Z',
          'deliveryStatus': 'sent',
        };

        socketService.onNewChatMessage!(payload);
        socketService.onNewChatMessage!(payload);

        expect(provider.conversationFor('appt-1')?.unreadCount, 1);
        expect(provider.incomingBanner?.messageId, 'msg-dup');
        expect(alertSound.playCount, 1);
      },
    );

    test('rapid messages update the banner once per sound window', () {
      provider.conversations = [
        _conversation(appointmentId: 'appt-1', patientId: 'patient-1'),
      ];

      socketService.onNewChatMessage!({
        'id': 'msg-1',
        'appointmentId': 'appt-1',
        'conversationId': 'patient-1',
        'patientId': 'patient-1',
        'senderId': 'patient-1',
        'senderName': 'Amina',
        'receiverId': 'doctor-1',
        'message': 'One',
        'createdAt': '2026-08-31T10:00:00.000Z',
        'deliveryStatus': 'sent',
      });
      socketService.onNewChatMessage!({
        'id': 'msg-2',
        'appointmentId': 'appt-1',
        'conversationId': 'patient-1',
        'patientId': 'patient-1',
        'senderId': 'patient-1',
        'senderName': 'Amina',
        'receiverId': 'doctor-1',
        'message': 'Two',
        'createdAt': '2026-08-31T10:00:01.000Z',
        'deliveryStatus': 'sent',
      });

      expect(provider.incomingBanner?.preview, 'Two');
      expect(provider.conversationFor('appt-1')?.unreadCount, 2);
      expect(alertSound.playCount, 1);
    });

    test('background shows a local notification from the realtime socket', () {
      provider.isAppResumed = false;
      push.firebaseReady = true;
      provider.conversations = [
        _conversation(appointmentId: 'appt-1', patientId: 'patient-1'),
      ];

      socketService.onNewChatMessage!({
        'id': 'msg-bg',
        'appointmentId': 'appt-1',
        'conversationId': 'patient-1',
        'patientId': 'patient-1',
        'senderId': 'patient-1',
        'senderName': 'Amina',
        'receiverId': 'doctor-1',
        'message': 'Hello Doctor',
        'createdAt': '2026-08-31T10:00:00.000Z',
        'deliveryStatus': 'sent',
      });

      expect(provider.incomingBanner, isNull);
      expect(alertSound.playCount, 0);
      expect(push.alerts, hasLength(1));
      expect(push.alerts.single, 'msg-bg');
      expect(provider.conversationFor('appt-1')?.unreadCount, 1);
    });

    test(
      'opening the conversation dismisses the banner and clears unread',
      () async {
        chatService.conversations = [
          _conversation(appointmentId: 'appt-1', patientId: 'patient-1'),
        ];
        chatService.thread = [];
        await provider.loadConversations();

        socketService.onNewChatMessage!({
          'id': 'msg-open',
          'appointmentId': 'appt-1',
          'conversationId': 'patient-1',
          'patientId': 'patient-1',
          'senderId': 'patient-1',
          'senderName': 'Amina',
          'receiverId': 'doctor-1',
          'message': 'Hello Doctor',
          'createdAt': '2026-08-31T10:00:00.000Z',
          'deliveryStatus': 'sent',
        });
        expect(provider.incomingBanner, isNotNull);

        await provider.openConversation('appt-1');
        expect(provider.incomingBanner, isNull);
        expect(provider.conversationFor('appt-1')?.unreadCount, 0);
      },
    );
  });
}

ChatConversationModel _conversation({
  required String appointmentId,
  required String patientId,
}) {
  return ChatConversationModel(
    appointmentId: appointmentId,
    scheduledAt: DateTime.utc(2026, 8, 31, 9),
    patientId: patientId,
    patientName: patientId,
    unreadCount: 0,
    peerUserId: patientId,
  );
}

class FakeChatAlertSound extends ChatAlertSound {
  int playCount = 0;

  @override
  Future<void> play() async {
    playCount++;
  }
}

class FakePushAlert extends Fake implements PushNotificationService {
  @override
  bool firebaseReady = false;

  final List<String> alerts = [];

  @override
  Future<void> showChatAlert({
    required String title,
    required String body,
    required String appointmentId,
    String? conversationId,
    String? messageId,
    String? senderId,
    bool soundOnly = false,
  }) async {
    alerts.add(messageId ?? title);
  }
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
}

class FakeTokens extends Fake implements TokenStorageService {
  @override
  Future<String?> getAccessToken() async => 'token';
}
