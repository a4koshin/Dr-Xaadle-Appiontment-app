import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the patient's chosen app language.
class LocaleStorageService {
  LocaleStorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _localeKey = 'app_locale';

  final FlutterSecureStorage _storage;

  Future<String?> readLocaleCode() {
    return _storage.read(key: _localeKey);
  }

  Future<void> saveLocaleCode(String localeCode) {
    return _storage.write(key: _localeKey, value: localeCode);
  }
}
