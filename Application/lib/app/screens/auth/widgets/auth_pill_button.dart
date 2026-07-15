import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AuthPillButton extends StatelessWidget {
  const AuthPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.variant = AuthPillButtonVariant.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final AuthPillButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final borderRadius = BorderRadius.circular(10.r);

    final child = isLoading
        ? SizedBox(
            height: 20.h,
            width: 20.w,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: variant == AuthPillButtonVariant.primary
                  ? AppColors.textOnPrimary
                  : AppColors.primary,
            ),
          )
        : Text(
            label,
            style: AppTextStyles.button.copyWith(
              fontSize: 15.sp,
              color: variant == AuthPillButtonVariant.primary
                  ? AppColors.textOnPrimary
                  : AppColors.textPrimary,
            ),
          );

    return SizedBox(
      width: double.infinity,
      height: 48.h,
      child: switch (variant) {
        AuthPillButtonVariant.primary => ElevatedButton(
            onPressed: enabled ? onPressed : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnPrimary,
              disabledBackgroundColor:
                  AppColors.primary.withValues(alpha: 0.45),
              elevation: 0,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: borderRadius),
            ),
            child: child,
          ),
        AuthPillButtonVariant.outline => OutlinedButton(
            onPressed: enabled ? onPressed : null,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.fieldFill,
              foregroundColor: AppColors.textPrimary,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(borderRadius: borderRadius),
            ),
            child: child,
          ),
      },
    );
  }
}

enum AuthPillButtonVariant { primary, outline }
