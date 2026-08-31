import 'package:dr_xaadle/app/models/chat_conversation_model.dart';
import 'package:dr_xaadle/app/services/push_notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses a safe chat notification title without medical content', () {
    expect(
      safeChatNotificationTitle(fromDoctor: true, senderName: 'Dr Xaadle'),
      'New message from Dr Xaadle',
    );
    expect(
      safeChatNotificationTitle(fromDoctor: false, senderName: 'Amina Ali'),
      'New message from Amina',
    );
    expect(safeChatNotificationBody, 'You have a new message.');
    expect(safeChatNotificationBody.contains('diagnosis'), isFalse);
  });

  test(
    'chat notifications use a versioned channel and the OS default sound',
    () {
      expect(androidMessagesChannelId, 'dr_xaadle_messages_v2');
      expect(androidMessagesChannelId, isNot(androidLegacyAlertsChannelId));
      expect(
        defaultAndroidNotificationSoundUri,
        'content://settings/system/notification_sound',
      );
      expect(darwinDefaultNotificationSound, 'default');
    },
  );

  test('parses unreadCount from the conversation payload', () {
    final conversation = ChatConversationModel.fromJson({
      'appointmentId': 'appt-1',
      'scheduledAt': '2026-08-31T10:00:00.000Z',
      'patientId': 'patient-1',
      'patientName': 'Amina',
      'unreadCount': 4,
    });

    expect(conversation.unreadCount, 4);
    expect(conversation.copyWith(unreadCount: 0).unreadCount, 0);
  });
}
