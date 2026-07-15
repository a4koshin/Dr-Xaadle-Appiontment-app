import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Centered loading indicator with optional message.
class AppLoadingSpinner extends StatelessWidget {
  const AppLoadingSpinner({
    super.key,
    this.message,
    this.size = 36,
    this.fullScreen = false,
  });

  final String? message;
  final double size;
  final bool fullScreen;

  @override
  Widget build(BuildContext context) {
    final spinner = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: const CircularProgressIndicator(strokeWidth: 3),
        ),
        if (message != null) ...[
          SizedBox(height: 16.h),
          Text(
            message!,
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );

    if (fullScreen) {
      return ColoredBox(
        color: AppColors.background,
        child: Center(child: spinner),
      );
    }
    return Center(child: spinner);
  }
}
