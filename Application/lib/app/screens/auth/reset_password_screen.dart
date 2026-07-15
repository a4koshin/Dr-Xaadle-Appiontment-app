import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../design/app_iconly_icons.dart';
import '../../state/auth_provider.dart';
import '../../widgets/app_error_box.dart';
import 'widgets/auth_pill_button.dart';
import 'widgets/auth_pill_text_field.dart';
import 'widgets/auth_split_scaffold.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.email,
  });

  final String email;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final success = await authProvider.resetPassword(
      email: widget.email,
      code: _codeController.text.trim(),
      newPassword: _passwordController.text,
    );

    if (!success || !mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Password reset successful. Please sign in.'),
      ),
    );

    AppRouter.goLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    return AuthSplitScaffold(
      title: 'Reset password',
      subtitle: 'Enter the code sent to ${widget.email} and choose a new password.',
      alternateActionLabel: 'Sign in',
      onAlternateAction: () => AppRouter.goLogin(context),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthPillTextField(
              controller: _codeController,
              hint: '6-digit code',
              icon: AppIconly.shield,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              validator: (value) {
                if (value == null || value.trim().length != 6) {
                  return 'Enter the 6-digit code';
                }
                return null;
              },
            ),
            SizedBox(height: 14.h),
            AuthPillTextField(
              controller: _passwordController,
              hint: 'New password',
              icon: AppIconly.shield,
              obscureText: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              validator: (value) {
                if (value == null || value.length < 6) {
                  return 'Password must be at least 6 characters';
                }
                return null;
              },
            ),
            SizedBox(height: 14.h),
            AuthPillTextField(
              controller: _confirmPasswordController,
              hint: 'Confirm password',
              icon: AppIconly.shield,
              obscureText: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _handleSubmit(),
              autofillHints: const [AutofillHints.newPassword],
              validator: (value) {
                if (value != _passwordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
            SizedBox(height: 20.h),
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
                  label: 'Reset password',
                  isLoading: authProvider.isLoading,
                  onPressed: authProvider.isLoading ? null : _handleSubmit,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
