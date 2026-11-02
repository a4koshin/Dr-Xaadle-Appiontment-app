import 'package:dr_xaadle/app/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig URLs', () {
    test('vps and local constants include /api', () {
      expect(AppConfig.vpsBaseUrl, 'https://api.drxaadle.com/api');
      expect(AppConfig.localBaseUrl, 'http://localhost:4000/api');
    });

    test('baseUrl follows useVpsApi', () {
      if (AppConfig.useVpsApi) {
        expect(AppConfig.baseUrl, AppConfig.vpsBaseUrl);
      } else {
        expect(
          AppConfig.baseUrl,
          anyOf(AppConfig.localBaseUrl, 'http://10.0.2.2:4000/api'),
        );
      }
    });

    test('socketUrl derives host from baseUrl without /api path', () {
      final uri = Uri.parse(AppConfig.baseUrl);
      final socket = Uri.parse(AppConfig.socketUrl);
      expect(socket.scheme, uri.scheme);
      expect(socket.host, uri.host);
      expect(socket.path, isEmpty);
    });
  });
}
