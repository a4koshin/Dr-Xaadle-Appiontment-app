import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_fonts.dart';
import '../design/app_text_styles.dart';
import 'app_confirm_dialog.dart';

/// Minimal plain log-out text action for profile screens.
class LogoutButton extends StatelessWidget {
  const LogoutButton({
    super.key,
    required this.onLogout,
    this.isLoading = false,
    this.label = 'Log out',
    this.confirmTitle = 'Log out?',
    this.confirmMessage =
        'You will need to sign in again to access your account.',
    this.confirmLabel = 'Log out',
    this.alignment = Alignment.center,
  });

  final VoidCallback onLogout;
  final bool isLoading;
  final String label;
  final String confirmTitle;
  final String confirmMessage;
  final String confirmLabel;
  final Alignment alignment;

  Future<void> _handleTap(BuildContext context) async {
    if (isLoading) {
      return;
    }

    final confirmed = await AppConfirmDialog.show(
      context,
      title: confirmTitle,
      message: confirmMessage,
      confirmLabel: confirmLabel,
    );

    if (confirmed == true && context.mounted) {
      onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: TextButton(
        onPressed: isLoading ? null : () => _handleTap(context),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.error,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.error,
                ),
              )
            : Text(
                label,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.error,
                  fontSize: 15,
                  fontWeight: AppFonts.light,
                ),
              ),
      ),
    );
  }
}
