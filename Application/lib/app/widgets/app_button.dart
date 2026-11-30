import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_responsive.dart';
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
    final minHeight = AppResponsive.controlHeight;

    Widget labelRow({required Color? iconColor, required TextStyle style}) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20.sp, color: iconColor),
            SizedBox(width: 8.w),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: style.copyWith(height: 1.2),
            ),
          ),
        ],
      );
    }

    final loading = SizedBox(
      height: 20,
      width: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        color: variant == AppButtonVariant.secondary
            ? AppColors.textOnSecondary
            : AppColors.textOnPrimary,
      ),
    );

    final child = isLoading
        ? loading
        : labelRow(
            iconColor: switch (variant) {
              AppButtonVariant.primary => AppColors.textOnPrimary,
              AppButtonVariant.secondary => AppColors.textOnSecondary,
              AppButtonVariant.outline => AppColors.primary,
              AppButtonVariant.text => AppColors.primary,
            },
            style: _textStyle,
          );

    final button = switch (variant) {
      AppButtonVariant.primary => ElevatedButton(
          onPressed: enabled ? onPressed : null,
          style: ElevatedButton.styleFrom(
            minimumSize: Size(0, minHeight),
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
          ),
          child: child,
        ),
      AppButtonVariant.secondary => ElevatedButton(
          onPressed: enabled ? onPressed : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.secondary,
            foregroundColor: AppColors.textOnSecondary,
            minimumSize: Size(0, minHeight),
            elevation: 0,
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            disabledBackgroundColor:
                AppColors.secondary.withValues(alpha: 0.5),
          ),
          child: child,
        ),
      AppButtonVariant.outline => OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            minimumSize: Size(0, minHeight),
            padding: EdgeInsets.symmetric(horizontal: 16.w),
          ),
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
