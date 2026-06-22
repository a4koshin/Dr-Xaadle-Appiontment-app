class GoogleOAuthConfig {
  const GoogleOAuthConfig({
    this.webClientId,
    this.iosClientId,
    this.androidClientId,
  });

  final String? webClientId;
  final String? iosClientId;
  final String? androidClientId;

  factory GoogleOAuthConfig.fromJson(Map<String, dynamic> json) {
    return GoogleOAuthConfig(
      webClientId: _readId(json['webClientId']),
      iosClientId: _readId(json['iosClientId']),
      androidClientId: _readId(json['androidClientId']),
    );
  }

  static String? _readId(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return value;
    }
    return null;
  }
}
