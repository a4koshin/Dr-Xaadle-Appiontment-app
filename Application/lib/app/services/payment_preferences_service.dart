import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';

/// Persists the patient's saved EVC Plus payment number locally.
///
/// Scoped per [userId] so switching accounts on the same device never leaks
/// one patient's saved number into another patient's payment method screen.
class PaymentPreferencesService {
  PaymentPreferencesService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  String _keyFor(String userId) => '${AppConfig.evcPlusPhoneKey}_$userId';

  Future<String?> getEvcPlusPhone(String userId) {
    return _storage.read(key: _keyFor(userId));
  }

  Future<void> saveEvcPlusPhone(String userId, String phone) {
    return _storage.write(key: _keyFor(userId), value: phone);
  }

  Future<void> clearEvcPlusPhone(String userId) {
    return _storage.delete(key: _keyFor(userId));
  }
}
