import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';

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
    final borderRadius = BorderRadius.circular(12);

    final child = isLoading
        ? SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: variant == AuthPillButtonVariant.primary
                  ? AppColors.textOnPrimary
                  : AppColors.primary,
            ),
          )
        : Text(
            label,
            style: AppTextStyles.button.copyWith(
              color: variant == AuthPillButtonVariant.primary
                  ? AppColors.textOnPrimary
                  : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          );

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: switch (variant) {
        AuthPillButtonVariant.primary => ElevatedButton(
            onPressed: enabled ? onPressed : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnPrimary,
              disabledBackgroundColor:
                  AppColors.primary.withValues(alpha: 0.5),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: borderRadius),
            ),
            child: child,
          ),
        AuthPillButtonVariant.outline => OutlinedButton(
            onPressed: enabled ? onPressed : null,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(borderRadius: borderRadius),
            ),
            child: child,
          ),
      },
    );
  }
}

enum AuthPillButtonVariant { primary, outline }
