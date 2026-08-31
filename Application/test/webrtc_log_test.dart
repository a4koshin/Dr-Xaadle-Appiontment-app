import 'package:dr_xaadle/app/utils/webrtc_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('detects STUN without treating TURN as present', () {
    const servers = [
      {'urls': 'stun:stun.l.google.com:19302'},
    ];
    expect(iceConfigHasStun(servers), isTrue);
    expect(iceConfigHasTurn(servers), isFalse);
  });

  test('detects TURN urls without reading credentials', () {
    const servers = [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'turn:turn.example.com:3478', 'username': 'x'},
    ];
    expect(iceConfigHasStun(servers), isTrue);
    expect(iceConfigHasTurn(servers), isTrue);
  });
}
