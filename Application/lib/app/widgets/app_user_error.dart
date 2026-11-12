/// User-facing error copy — never expose raw Prisma / stack traces.
class AppUserError {
  const AppUserError({
    required this.title,
    required this.message,
    this.icon = AppUserErrorIcon.generic,
  });

  final String title;
  final String message;
  final AppUserErrorIcon icon;
}

enum AppUserErrorIcon { generic, connection, server, session }

/// Maps raw API / network errors into short titles and friendly messages.
AppUserError resolveAppUserError(String? raw) {
  final text = (raw ?? '').trim();
  final lower = text.toLowerCase();

  if (text.isEmpty) {
    return const AppUserError(
      title: 'Something went wrong',
      message: 'Please try again in a moment.',
    );
  }

  if (_looksLikeConnection(lower)) {
    return const AppUserError(
      title: 'Connection issue',
      message:
          'We couldn’t reach the server. Check your internet connection and try again.',
      icon: AppUserErrorIcon.connection,
    );
  }

  if (_looksLikeTimeout(lower)) {
    return const AppUserError(
      title: 'Request timed out',
      message: 'The server took too long to respond. Please try again.',
      icon: AppUserErrorIcon.connection,
    );
  }

  if (_looksLikeAuth(lower)) {
    return const AppUserError(
      title: 'Session expired',
      message: 'Please sign in again to continue.',
      icon: AppUserErrorIcon.session,
    );
  }

  if (_looksLikeValidation(lower)) {
    return const AppUserError(
      title: 'Check your details',
      message:
          'Please describe your symptoms in at least 5 characters, then try again.',
    );
  }

  if (_looksLikeTechnical(lower)) {
    return const AppUserError(
      title: 'Couldn’t load your data',
      message:
          'We’re having trouble loading this screen right now. Please try again. If it keeps happening, restart the app or contact support.',
      icon: AppUserErrorIcon.server,
    );
  }

  // Already human-readable (short).
  if (text.length <= 160 && !text.contains('\n') && !_looksLikeTechnical(lower)) {
    return AppUserError(
      title: 'Something went wrong',
      message: text,
    );
  }

  return const AppUserError(
    title: 'Something went wrong',
    message: 'Please try again. If the problem continues, contact support.',
    icon: AppUserErrorIcon.generic,
  );
}

/// Safe single-line message for inline banners / snackbars.
String friendlyErrorMessage(String? raw) {
  return resolveAppUserError(raw).message;
}

bool _looksLikeConnection(String lower) {
  return lower.contains('unable to reach') ||
      lower.contains('connection error') ||
      lower.contains('connection refused') ||
      lower.contains('network') ||
      lower.contains('socketexception') ||
      lower.contains('failed host lookup') ||
      lower.contains('no internet') ||
      lower.contains('offline');
}

bool _looksLikeTimeout(String lower) {
  return lower.contains('timed out') ||
      lower.contains('timeout') ||
      lower.contains('time out');
}

bool _looksLikeAuth(String lower) {
  return lower.contains('unauthorized') ||
      lower.contains('unauthenticated') ||
      lower.contains('jwt') ||
      lower.contains('token expired') ||
      lower.contains('please log in') ||
      lower.contains('please sign in');
}

bool _looksLikeValidation(String lower) {
  return lower.contains('too small') ||
      lower.contains('too big') ||
      lower.contains('expected string to have') ||
      lower.contains('invalid_type') ||
      lower.contains('invalid input') ||
      (lower.contains('expected') && lower.contains('characters'));
}

bool _looksLikeTechnical(String lower) {
  return lower.contains('prisma') ||
      lower.contains('invocation') ||
      lower.contains('sql') ||
      lower.contains('stack') ||
      lower.contains('exception') ||
      lower.contains('error:') ||
      lower.contains('econnrefused') ||
      (lower.contains('column') && lower.contains('does not exist')) ||
      (lower.contains('relation') && lower.contains('does not exist')) ||
      lower.contains('internal server') ||
      lower.contains('status code') ||
      lower.contains('dioexception') ||
      RegExp(r'\bat\s+\S+\.\w+').hasMatch(lower);
}
