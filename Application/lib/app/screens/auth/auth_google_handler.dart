import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../../../router/app_router.dart';

/// Shared Google sign-in handler for login and register screens.
Future<void> handleGoogleSignIn(BuildContext context) async {
  final authProvider = context.read<AuthProvider>();
  authProvider.clearError();

  final success = await authProvider.signInWithGoogle();
  if (!success || !context.mounted) {
    return;
  }

  final user = authProvider.currentUser;
  if (user == null) {
    return;
  }

  AppRouter.goHomeForRole(context, user.role);
}
