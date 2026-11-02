import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../../widgets/app_error_box.dart';
import '../patient/patient_formatters.dart';
import 'auth_google_handler.dart';
import 'widgets/auth_phone_field.dart';
import 'widgets/auth_pill_button.dart';
import 'widgets/auth_split_scaffold.dart';
import 'widgets/google_auth_button.dart';
import '../../../l10n/app_localizations.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  bool _isNoAccountError(String? message) {
    final text = (message ?? '').toLowerCase();
    return text.contains('no account found');
  }

  Future<void> _handleSignIn() async {
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final phone = normalizePhoneNumber(_phoneController.text.trim());
    final success = await authProvider.sendPhoneOtp(
      phone: phone,
      purpose: 'login',
    );

    if (!mounted) {
      return;
    }

    // Unregistered number → start registration OTP instead of showing an error.
    if (!success && _isNoAccountError(authProvider.errorMessage)) {
      authProvider.clearError();
      final registerStarted = await authProvider.sendPhoneOtp(
        phone: phone,
        purpose: 'register',
      );
      if (!registerStarted || !mounted) {
        return;
      }
      AppRouter.goPhoneOtpVerification(
        context,
        phone: phone,
        purpose: 'register',
      );
      return;
    }

    if (!success) {
      return;
    }

    AppRouter.goPhoneOtpVerification(
      context,
      phone: phone,
      purpose: 'login',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AuthSplitScaffold(
      title: l10n.signIn,
      subtitle: l10n.signInSubtitle,
      alternateActionLabel: l10n.register,
      onAlternateAction: () => AppRouter.goRegister(context),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthPhoneField(
              controller: _phoneController,
              onSubmitted: (_) => _handleSignIn(),
              hintText: l10n.phoneNumberHint,
              invalidMessage: l10n.invalidPhoneNumber,
            ),
            SizedBox(height: 24.h),
            Consumer<AuthProvider>(
              builder: (context, authProvider, child) {
                if (authProvider.errorMessage != null) {
                  return Padding(
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: AppErrorBox(
                      message: authProvider.errorMessage!,
                      onDismiss: authProvider.clearError,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            Consumer<AuthProvider>(
              builder: (context, authProvider, child) {
                return AuthPillButton(
                  label: l10n.signIn,
                  isLoading: authProvider.isLoading,
                  onPressed: authProvider.isLoading ? null : _handleSignIn,
                );
              },
            ),
            SizedBox(height: 20.h),
            AuthDivider(text: l10n.or),
            SizedBox(height: 20.h),
            Consumer<AuthProvider>(
              builder: (context, authProvider, child) {
                final isBusy =
                    authProvider.isLoading || authProvider.isGoogleLoading;
                return GoogleAuthButton(
                  isLoading: authProvider.isGoogleLoading,
                  label: l10n.continueWithGoogle,
                  onPressed:
                      isBusy ? null : () => handleGoogleSignIn(context),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
