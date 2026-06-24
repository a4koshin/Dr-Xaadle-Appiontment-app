import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';

/// Mint text action used in auth headers (e.g. Register / Sign in).
class AuthHeaderLink extends StatelessWidget {
  const AuthHeaderLink({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  static TextStyle textStyle({Color? color}) {
    return AppTextStyles.label.copyWith(
      color: color ?? AppColors.navActive,
      fontWeight: FontWeight.w700,
      fontSize: 17,
      height: 1.2,
      letterSpacing: 0.1,
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.navActive,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        overlayColor: AppColors.navActive.withValues(alpha: 0.14),
      ),
      child: Text(label, style: textStyle()),
    );
  }
}
