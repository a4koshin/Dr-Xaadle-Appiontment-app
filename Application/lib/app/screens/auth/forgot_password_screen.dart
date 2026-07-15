import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_iconly_icons.dart';
import '../../state/auth_provider.dart';
import '../../widgets/app_error_box.dart';
import 'widgets/auth_pill_button.dart';
import 'widgets/auth_pill_text_field.dart';
import 'widgets/auth_split_scaffold.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final email = _emailController.text.trim();
    final success = await authProvider.forgotPassword(email: email);

    if (!success || !mounted) {
      return;
    }

    AppRouter.goResetPassword(context, email: email);
  }

  @override
  Widget build(BuildContext context) {
    return AuthSplitScaffold(
      title: 'Forgot password',
      subtitle:
          'Enter your email and we will send you a verification code to reset your password.',
      alternateActionLabel: 'Sign in',
      onAlternateAction: () => AppRouter.goLogin(context),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthPillTextField(
              controller: _emailController,
              hint: 'Email address',
              icon: AppIconly.message,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => _handleSubmit(),
              validator: (value) {
                if (value == null || !value.contains('@')) {
                  return 'Enter a valid email';
                }
                return null;
              },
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
                  label: 'Send code',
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
