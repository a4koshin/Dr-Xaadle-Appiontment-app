import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

class AppConfig {
  /// Set this when testing on a **physical device** on the same Wi‑Fi (your Mac's LAN IP).
  /// Leave `null` for emulator/simulator auto-detection.
  static const String? physicalDeviceBaseUrl = 'http://192.168.8.116:4000/api';

  /// Backend base URL — Android emulator uses 10.0.2.2 to reach the host machine.
  static String get baseUrl {
    if (physicalDeviceBaseUrl != null) {
      return physicalDeviceBaseUrl!;
    }
    if (kIsWeb) {
      return 'http://localhost:4000/api';
    }
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:4000/api';
    }
    return 'http://localhost:4000/api';
  }

  /// Socket.IO server URL (same host as [baseUrl], without `/api`).
  static String get socketUrl {
    final uri = Uri.parse(baseUrl);
    final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);
    return '${uri.scheme}://${uri.host}:$port';
  }

  // App name
  static const String appName = 'Dr. Xaadle';

  // Keys used to store tokens in secure storage
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userRoleKey = 'user_role';
  static const String userIdKey = 'user_id';
  static const String deviceIdKey = 'device_id';
  static const String lastFcmTokenKey = 'last_fcm_token';
  static const String lastVoipTokenKey = 'last_voip_token';
  static const String evcPlusPhoneKey = 'evc_plus_phone';

  // Token expiry (must match backend — 15 minutes)
  static const int tokenExpiryMinutes = 15;

  /// Optional: set your Google OAuth Web client ID (from Google Cloud Console).
  /// If null, the app fetches it from GET /auth/google-config.
  static const String? googleWebClientId = null;

  /// Optional: iOS Google OAuth client ID (from Google Cloud Console).
  /// If null, the app uses `iosClientId` from GET /auth/google-config.
  /// iOS also needs GIDClientID + CFBundleURLTypes in ios/Runner/Info.plist.
  static const String? googleIosClientId = null;

  /// Builds the iOS URL scheme Google Sign-In needs in Info.plist.
  static String? reversedGoogleClientId(String? clientId) {
    const suffix = '.apps.googleusercontent.com';
    if (clientId == null || !clientId.endsWith(suffix)) {
      return null;
    }
    final idPrefix = clientId.substring(0, clientId.length - suffix.length);
    return 'com.googleusercontent.apps.$idPrefix';
  }
}
