import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../patient_formatters.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PatientTodayAvailabilitySection extends StatelessWidget {
  const PatientTodayAvailabilitySection({
    super.key,
    required this.dateLabel,
    required this.slots,
    required this.onSeeAll,
  });

  final String dateLabel;
  final List<Map<String, dynamic>> slots;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Today's Availability",
                    style: AppTextStyles.heading4.copyWith(
                      color: AppColors.secondary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    dateLabel,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: onSeeAll,
              child: Text(
                'See all →',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        if (slots.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.h),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(
                  AppIconly.emptyCalendar,
                  color: AppColors.textMuted,
                  size: 22.sp,
                ),
                SizedBox(width: 12.w),
                Text(
                  'No slots available today',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 44.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: slots.length,
              separatorBuilder: (_, _) => SizedBox(width: 8.w),
              itemBuilder: (context, index) {
                final slot = slots[index];
                final startTime = slot['startTime'];
                final label = startTime is String
                    ? formatSlotTimeAmPm(startTime)
                    : 'Slot';

                return Container(
                  padding: EdgeInsets.symmetric(horizontal: 14.w),
                  decoration: BoxDecoration(
                    color: AppColors.slotChipBg,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: AppColors.primaryLight),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        AppIconly.time,
                        size: 16.sp,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        label,
                        style: AppTextStyles.label.copyWith(
                          color: AppColors.primaryDark,
                          fontSize: 13.sp,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
