import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/auth_provider.dart';
import '../../widgets/app_error_box.dart';
import '../patient/patient_formatters.dart';
import 'auth_google_handler.dart';
import 'widgets/auth_phone_field.dart';
import 'widgets/auth_pill_button.dart';
import 'widgets/auth_split_scaffold.dart';
import 'widgets/google_auth_button.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleContinue() async {
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final phone = normalizePhoneNumber(_phoneController.text.trim());
    final success = await authProvider.sendPhoneOtp(
      phone: phone,
      purpose: 'register',
    );

    if (!success || !mounted) {
      return;
    }

    AppRouter.goPhoneOtpVerification(
      context,
      phone: phone,
      purpose: 'register',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthSplitScaffold(
      title: 'Register',
      subtitle:
          'Create your account with your phone number. We will verify it with a code.',
      alternateActionLabel: 'Sign in',
      onAlternateAction: () => AppRouter.goLogin(context),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthPhoneField(
              controller: _phoneController,
              onSubmitted: (_) => _handleContinue(),
            ),
            SizedBox(height: 12.h),
            Text(
              'A 6-digit code will be sent to your phone via SMS.',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textMuted,
                fontSize: 12.sp,
                height: 1.4,
              ),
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
                  label: 'Send verification code',
                  isLoading: authProvider.isLoading,
                  onPressed:
                      authProvider.isLoading ? null : _handleContinue,
                );
              },
            ),
            SizedBox(height: 20.h),
            const AuthDivider(),
            SizedBox(height: 20.h),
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
