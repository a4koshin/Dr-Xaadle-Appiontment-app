import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
      fontSize: 13.sp,
      height: 1.2,
      letterSpacing: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.navActive,
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 6.h),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        overlayColor: AppColors.navActive.withValues(alpha: 0.1),
      ),
      child: Text(label, style: textStyle()),
    );
  }
}
