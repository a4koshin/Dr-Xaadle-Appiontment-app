import 'package:google_sign_in/google_sign_in.dart';

import '../config/app_config.dart';

/// Wraps the Google Sign-In SDK to obtain an ID token for the backend.
class GoogleSignInService {
  GoogleSignIn? _googleSignIn;
  String? _webClientId;
  String? _iosClientId;

  Future<void> configure({
    String? webClientId,
    String? iosClientId,
  }) async {
    if (webClientId != null && webClientId.isNotEmpty) {
      _webClientId = webClientId;
    }
    if (iosClientId != null && iosClientId.isNotEmpty) {
      _iosClientId = iosClientId;
    }

    _googleSignIn = GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: _webClientId ?? AppConfig.googleWebClientId,
      clientId: _iosClientId ?? AppConfig.googleIosClientId,
    );
  }

  Future<String?> signInAndGetIdToken() async {
    if (_googleSignIn == null) {
      await configure();
    }

    final googleSignIn = _googleSignIn!;
    await googleSignIn.signOut();

    final account = await googleSignIn.signIn();
    if (account == null) {
      return null;
    }

    final auth = await account.authentication;
    return auth.idToken;
  }
}
