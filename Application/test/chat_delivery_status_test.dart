import 'package:dr_xaadle/app/models/chat_message_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses delivery statuses used by the socket payload', () {
    expect(parseChatDeliveryStatus('sent'), ChatDeliveryStatus.sent);
    expect(parseChatDeliveryStatus('delivered'), ChatDeliveryStatus.delivered);
    expect(parseChatDeliveryStatus('read'), ChatDeliveryStatus.read);
    expect(parseChatDeliveryStatus('failed'), ChatDeliveryStatus.failed);
    expect(parseChatDeliveryStatus('sending'), ChatDeliveryStatus.sending);
  });

  test('replaces an optimistic message without changing clientMessageId', () {
    final local = ChatMessageModel(
      id: 'local-1',
      appointmentId: 'appt-1',
      senderId: 'patient-1',
      message: 'Hello',
      createdAt: DateTime.utc(2026, 8, 31, 10),
      clientMessageId: 'client-1',
      deliveryStatus: ChatDeliveryStatus.sending,
    );

    final confirmed = local.copyWith(
      id: 'msg-1',
      deliveryStatus: ChatDeliveryStatus.sent,
    );

    expect(confirmed.id, 'msg-1');
    expect(confirmed.clientMessageId, 'client-1');
    expect(confirmed.deliveryStatus, ChatDeliveryStatus.sent);
  });
}
