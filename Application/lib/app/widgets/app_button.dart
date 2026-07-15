import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum AppButtonVariant { primary, secondary, outline, text }

/// Reusable button used across auth, booking, and profile flows.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.isExpanded = true,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool isExpanded;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final child = isLoading
        ? SizedBox(
            height: 22.h,
            width: 22.w,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.textOnPrimary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20.sp),
                SizedBox(width: 8.w),
              ],
              Text(label, style: _textStyle),
            ],
          );

    final button = switch (variant) {
      AppButtonVariant.primary => ElevatedButton(
          onPressed: enabled ? onPressed : null,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 48),
            disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
          ),
          child: child,
        ),
      AppButtonVariant.secondary => ElevatedButton(
          onPressed: enabled ? onPressed : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.secondary,
            foregroundColor: AppColors.textOnSecondary,
            minimumSize: const Size(0, 48),
            elevation: 0,
            disabledBackgroundColor: AppColors.secondary.withValues(alpha: 0.5),
          ),
          child: isLoading
              ? SizedBox(
                  height: 22.h,
                  width: 22.w,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.textOnSecondary,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20.sp, color: AppColors.textOnSecondary),
                      SizedBox(width: 8.w),
                    ],
                    Text(
                      label,
                      style: AppTextStyles.button.copyWith(
                        color: AppColors.textOnSecondary,
                      ),
                    ),
                  ],
                ),
        ),
      AppButtonVariant.outline => OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          child: child,
        ),
      AppButtonVariant.text => TextButton(
          onPressed: enabled ? onPressed : null,
          child: child,
        ),
    };

    if (isExpanded) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }

  TextStyle get _textStyle {
    return switch (variant) {
      AppButtonVariant.primary => AppTextStyles.button,
      AppButtonVariant.secondary => AppTextStyles.button.copyWith(
          color: AppColors.textOnSecondary,
        ),
      AppButtonVariant.outline => AppTextStyles.button.copyWith(
          color: AppColors.primary,
        ),
      AppButtonVariant.text => AppTextStyles.label.copyWith(
          color: AppColors.primary,
        ),
    };
  }
}
