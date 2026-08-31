import 'package:dr_xaadle/app/models/chat_message_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chat delivery status defaults unknown values to sent', () {
    expect(parseChatDeliveryStatus(null), ChatDeliveryStatus.sent);
    expect(parseChatDeliveryStatus('nope'), ChatDeliveryStatus.sent);
  });
}
