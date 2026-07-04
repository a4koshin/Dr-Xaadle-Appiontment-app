import 'package:flutter/material.dart';

import '../services/locale_storage_service.dart';

/// Holds the patient's chosen app language and persists it across launches.
class LocaleProvider extends ChangeNotifier {
  LocaleProvider({required this.localeStorageService});

  final LocaleStorageService localeStorageService;

  /// Null means "follow system locale" until a choice is loaded/made.
  Locale? locale;

  Future<void> loadSavedLocale() async {
    final code = await localeStorageService.readLocaleCode();
    if (code == null || code.isEmpty) {
      return;
    }
    locale = Locale(code);
    notifyListeners();
  }

  Future<void> setLocale(Locale newLocale) async {
    locale = newLocale;
    notifyListeners();
    await localeStorageService.saveLocaleCode(newLocale.languageCode);
  }
}
