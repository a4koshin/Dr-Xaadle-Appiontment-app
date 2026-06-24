import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';

/// Persists the patient's saved EVC Plus payment number locally.
class PaymentPreferencesService {
  PaymentPreferencesService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  Future<String?> getEvcPlusPhone() {
    return _storage.read(key: AppConfig.evcPlusPhoneKey);
  }

  Future<void> saveEvcPlusPhone(String phone) {
    return _storage.write(key: AppConfig.evcPlusPhoneKey, value: phone);
  }

  Future<void> clearEvcPlusPhone() {
    return _storage.delete(key: AppConfig.evcPlusPhoneKey);
  }
}
