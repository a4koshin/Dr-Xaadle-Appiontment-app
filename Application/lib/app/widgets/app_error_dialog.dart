import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../design/app_colors.dart';
import '../design/app_fonts.dart';
import '../design/app_iconly_icons.dart';
import '../design/app_text_styles.dart';
import 'app_button.dart';
import 'app_user_error.dart';

enum AppErrorDialogAction { dismiss, retry }

/// Branded modal for load / connection failures — matches home card design.
class AppErrorDialog extends StatelessWidget {
  const AppErrorDialog({
    super.key,
    required this.error,
    this.retryLabel = 'Try again',
    this.dismissLabel = 'Dismiss',
    this.showRetry = true,
  });

  final AppUserError error;
  final String retryLabel;
  final String dismissLabel;
  final bool showRetry;

  static Future<AppErrorDialogAction?> show(
    BuildContext context, {
    required String? rawMessage,
    String retryLabel = 'Try again',
    String dismissLabel = 'Dismiss',
    bool showRetry = true,
  }) {
    final error = resolveAppUserError(rawMessage);
    return showDialog<AppErrorDialogAction>(
      context: context,
      barrierDismissible: true,
      barrierColor: AppColors.overlay,
      builder: (context) {
        return AppErrorDialog(
          error: error,
          retryLabel: retryLabel,
          dismissLabel: dismissLabel,
          showRetry: showRetry,
        );
      },
    );
  }

  /// Shows the branded load-error modal, then clears provider error state.
  static Future<AppErrorDialogAction?> presentLoadError(
    BuildContext context, {
    required String? message,
    required VoidCallback clearError,
  }) async {
    if (message == null || !context.mounted) {
      return null;
    }
    final action = await show(context, rawMessage: message);
    clearError();
    return action;
  }

  IconData get _icon {
    switch (error.icon) {
      case AppUserErrorIcon.connection:
        return Icons.wifi_off_rounded;
      case AppUserErrorIcon.server:
        return Icons.cloud_off_outlined;
      case AppUserErrorIcon.session:
        return AppIconly.shield;
      case AppUserErrorIcon.generic:
        return Icons.error_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      elevation: 12,
      shadowColor: AppColors.shadow,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 28.w),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(22.w, 24.h, 22.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 52.w,
                  height: 52.w,
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Icon(
                    _icon,
                    color: AppColors.error,
                    size: 26.sp,
                  ),
                ),
              ),
              SizedBox(height: 18.h),
              Text(
                error.title,
                style: AppTextStyles.heading4.copyWith(
                  color: AppColors.secondary,
                  fontSize: 18.sp,
                  fontWeight: AppFonts.medium,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                error.message,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 14.sp,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 22.h),
              if (showRetry)
                AppButton(
                  label: retryLabel,
                  onPressed: () =>
                      Navigator.of(context).pop(AppErrorDialogAction.retry),
                ),
              if (showRetry) SizedBox(height: 8.h),
              AppButton(
                label: dismissLabel,
                variant: showRetry
                    ? AppButtonVariant.outline
                    : AppButtonVariant.primary,
                onPressed: () =>
                    Navigator.of(context).pop(AppErrorDialogAction.dismiss),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
