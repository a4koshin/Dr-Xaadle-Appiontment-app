import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_text_field.dart';
import 'widgets/auth_back_button.dart';
import '../../../router/app_router.dart';

class PhoneOtpVerificationScreen extends StatefulWidget {
  const PhoneOtpVerificationScreen({
    super.key,
    required this.phone,
    required this.purpose,
  });

  final String phone;
  final String purpose;

  @override
  State<PhoneOtpVerificationScreen> createState() =>
      _PhoneOtpVerificationScreenState();
}

class _PhoneOtpVerificationScreenState extends State<PhoneOtpVerificationScreen> {
  final _otpController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _resendCode() async {
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    await authProvider.sendPhoneOtp(
      phone: widget.phone,
      purpose: widget.purpose,
    );
  }

  Future<void> _verifyCode() async {
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    final code = _otpController.text.trim();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the 6-digit verification code')),
      );
      return;
    }

    if (widget.purpose == 'login') {
      final success = await authProvider.verifyPhoneOtpForLogin(
        phone: widget.phone,
        code: code,
      );

      if (!success || !mounted) {
        return;
      }

      final user = authProvider.currentUser;
      if (user == null) {
        return;
      }

      AppRouter.goHomeForRole(context, user.role);
      return;
    }

    final result = await authProvider.verifyPhoneOtpForRegister(
      phone: widget.phone,
      code: code,
    );

    if (result == null || !mounted) {
      return;
    }

    AppRouter.goCompleteRegistration(
      context,
      phone: result.phone,
      phoneVerificationToken: result.phoneVerificationToken,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLogin = widget.purpose == 'login';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthBackButton(),
              const SizedBox(height: 24),
              Text(
                'Verification Code',
                style: AppTextStyles.heading2.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'We sent a 6-digit code to ${widget.phone}',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              if (kDebugMode) ...[
                const SizedBox(height: 8),
                Text(
                  'Development: use code 000000',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              AppTextField(
                controller: _otpController,
                label: 'Verification code',
                hint: 'Enter 6-digit code',
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _verifyCode(),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _resendCode,
                  child: Text(
                    'Resend code',
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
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
                  return AppButton(
                    label: isLogin ? 'Verify & Sign In' : 'Verify & Continue',
                    isLoading: authProvider.isLoading,
                    onPressed: authProvider.isLoading ? null : _verifyCode,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
