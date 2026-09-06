import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import 'app_user_error.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Inline error banner for form and API errors.
class AppErrorBox extends StatelessWidget {
  const AppErrorBox({
    super.key,
    required this.message,
    this.onDismiss,
    this.icon = Icons.error_outline_rounded,
  });

  final String message;
  final VoidCallback? onDismiss;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final friendly = resolveAppUserError(message);
    final resolvedIcon = switch (friendly.icon) {
      AppUserErrorIcon.connection => Icons.wifi_off_rounded,
      AppUserErrorIcon.server => Icons.cloud_off_outlined,
      AppUserErrorIcon.session => Icons.shield_outlined,
      AppUserErrorIcon.generic => icon,
    };

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(resolvedIcon, color: AppColors.error, size: 18.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  friendly.title,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.secondary,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  friendly.message,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: Icon(
                Icons.close,
                size: 18.sp,
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}
