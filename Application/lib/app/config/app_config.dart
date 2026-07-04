class AppConfig {
  // Backend base URL — change this to your server IP when testing on a real device
  // For Android emulator use: http://10.0.2.2:4000/api
  // For iOS simulator use:    http://localhost:4000/api
  static const String baseUrl = 'http://192.168.100.182:4000/api';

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
