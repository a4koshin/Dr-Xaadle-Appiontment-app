import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/auth_provider.dart';
import '../../widgets/app_error_box.dart';
import '../patient/patient_formatters.dart';
import 'widgets/auth_pill_button.dart';
import 'widgets/auth_pill_text_field.dart';
import 'widgets/auth_split_scaffold.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
  final _formKey = GlobalKey<FormState>();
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

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final code = _otpController.text.trim();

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
    final displayPhone = formatDisplayPhone(widget.phone);

    return AuthSplitScaffold(
      title: 'Verification',
      subtitle: 'Enter the 6-digit code we sent to $displayPhone.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthPillTextField(
              controller: _otpController,
              hint: '6-digit code',
              icon: AppIconly.shield,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              onSubmitted: (_) => _verifyCode(),
              validator: (value) {
                if (value == null || value.trim().length != 6) {
                  return 'Enter the 6-digit verification code';
                }
                return null;
              },
            ),
            if (kDebugMode) ...[
              SizedBox(height: 12.h),
              Text(
                'Development: use code 000000',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ],
            SizedBox(height: 6.h),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _resendCode,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Resend code',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.primary,
                    fontSize: 13.sp,
                  ),
                ),
              ),
            ),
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
                  label: isLogin ? 'Verify & sign in' : 'Verify & continue',
                  isLoading: authProvider.isLoading,
                  onPressed: authProvider.isLoading ? null : _verifyCode,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
