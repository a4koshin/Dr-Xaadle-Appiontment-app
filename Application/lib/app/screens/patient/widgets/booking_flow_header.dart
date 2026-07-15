import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class BookingFlowHeader extends StatelessWidget {
  const BookingFlowHeader({
    super.key,
    required this.doctorName,
    required this.subtitle,
    required this.activeStep,
    this.totalSteps = 5,
    this.showNavigation = true,
  });

  final String doctorName;
  final String subtitle;
  final int activeStep;
  final int totalSteps;
  final bool showNavigation;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showNavigation) ...[
          Row(
            children: [
              Material(
                color: AppColors.fieldFill,
                borderRadius: BorderRadius.circular(12.r),
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(12.r),
                  child: SizedBox(
                    width: 40.w,
                    height: 40.h,
                    child: Icon(
                      AppIconly.arrowBack,
                      color: AppColors.secondary,
                      size: 20.sp,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Book with $doctorName',
                      style: AppTextStyles.heading4.copyWith(
                        color: AppColors.secondary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
        ],
        Row(
          children: List.generate(totalSteps, (index) {
            final isActive = index < activeStep;
            return Expanded(
              child: Container(
                height: 4.h,
                margin: EdgeInsets.only(right: index == totalSteps - 1 ? 0 : 6),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.primary : AppColors.border,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
