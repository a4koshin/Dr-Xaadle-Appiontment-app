import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_fonts.dart';
import '../design/app_text_styles.dart';
import 'app_confirm_dialog.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Minimal log-out action with a red outline.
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
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: isLoading ? null : () => _handleTap(context),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          backgroundColor: Colors.transparent,
          side: BorderSide(color: AppColors.error, width: 1.w),
          padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 14.h),
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 18.w,
                height: 18.h,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.error,
                ),
              )
            : Text(
                label,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.error,
                  fontSize: 15.sp,
                  fontWeight: AppFonts.light,
                ),
              ),
      ),
    );
  }
}
