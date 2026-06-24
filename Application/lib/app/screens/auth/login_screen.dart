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
import '../../../router/app_router.dart';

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

    if (!success || !mounted) {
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
    return AuthSplitScaffold(
      title: 'Sign in',
      subtitle:
          'Enter your phone number and we will send you a verification code.',
      alternateActionLabel: 'Register',
      onAlternateAction: () => AppRouter.goRegister(context),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthPhoneField(
              controller: _phoneController,
              onSubmitted: (_) => _handleSignIn(),
            ),
            const SizedBox(height: 24),
            Consumer<AuthProvider>(
              builder: (context, authProvider, child) {
                if (authProvider.errorMessage != null) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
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
                  label: 'Sign in',
                  isLoading: authProvider.isLoading,
                  onPressed: authProvider.isLoading ? null : _handleSignIn,
                );
              },
            ),
            const SizedBox(height: 20),
            const AuthDivider(),
            const SizedBox(height: 20),
            Consumer<AuthProvider>(
              builder: (context, authProvider, child) {
                final isBusy =
                    authProvider.isLoading || authProvider.isGoogleLoading;
                return GoogleAuthButton(
                  isLoading: authProvider.isGoogleLoading,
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
