import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import '../models/user_model.dart';
import '../state/auth_provider.dart';
import '../../router/app_router.dart';
import 'app_confirm_dialog.dart';
import 'app_text_field.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Shared delete-account confirmation and API flow.
abstract final class DeleteAccountHelper {
  static bool needsPasswordConfirmation(UserModel? user) {
    if (user == null) {
      return false;
    }
    final email = user.email?.trim();
    return email != null &&
        email.isNotEmpty &&
        !user.phone.startsWith('google_');
  }

  static Future<void> run(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;
    final needsPassword = needsPasswordConfirmation(user);

    String? password;
    if (needsPassword) {
      password = await _showPasswordDialog(context);
      if (password == null || !context.mounted) {
        return;
      }
    } else {
      final confirmed = await AppConfirmDialog.show(
        context,
        title: 'Delete your account?',
        message:
            'This permanently deletes your account and health data. This cannot be undone.',
        confirmLabel: 'Delete account',
      );
      if (confirmed != true || !context.mounted) {
        return;
      }
    }

    final success = await authProvider.deleteAccount(password: password);

    if (!context.mounted) {
      return;
    }

    if (success) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) {
          return;
        }
        AppRouter.goLogin(context);
      });
    } else if (authProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.errorMessage!)),
      );
    }
  }

  static Future<String?> _showPasswordDialog(BuildContext context) {
    return showDialog<String>(
      context: context,
      barrierColor: AppColors.overlay,
      builder: (dialogContext) => const _DeleteAccountPasswordDialog(),
    );
  }
}

class _DeleteAccountPasswordDialog extends StatefulWidget {
  const _DeleteAccountPasswordDialog();

  @override
  State<_DeleteAccountPasswordDialog> createState() =>
      _DeleteAccountPasswordDialogState();
}

class _DeleteAccountPasswordDialogState
    extends State<_DeleteAccountPasswordDialog> {
  final _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final password = _controller.text.trim();
    if (password.isEmpty) {
      setState(() {
        _errorText = 'Password is required.';
      });
      return;
    }

    Navigator.of(context).pop(password);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
      ),
      title: Text(
        'Delete your account?',
        style: AppTextStyles.heading4.copyWith(
          color: AppColors.secondary,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Enter your password to permanently delete your account and health data.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          SizedBox(height: 16.h),
          AppTextField(
            controller: _controller,
            label: 'Password',
            hint: 'Your account password',
            obscureText: true,
            textInputAction: TextInputAction.done,
            errorText: _errorText,
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: AppTextStyles.label.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(
            'Delete account',
            style: AppTextStyles.label.copyWith(
              color: AppColors.error,
            ),
          ),
        ),
      ],
    );
  }
}
