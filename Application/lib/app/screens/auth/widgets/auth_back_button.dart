import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AuthBackButton extends StatelessWidget {
  const AuthBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12.r),
        child: InkWell(
          onTap: () => Navigator.of(context).maybePop(),
          borderRadius: BorderRadius.circular(12.r),
          child: SizedBox(
            width: 40.w,
            height: 40.h,
            child: Icon(
              AppIconly.arrowBack,
              size: 20.sp,
              color: AppColors.secondary,
            ),
          ),
        ),
      ),
    );
  }
}
