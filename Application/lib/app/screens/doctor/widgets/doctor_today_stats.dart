import 'package:flutter/material.dart';

import '../../../design/app_fonts.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorTodayStats extends StatelessWidget {
  const DoctorTodayStats({
    super.key,
    required this.upcomingCount,
    required this.completed,
    required this.earned,
    required this.patients,
    required this.onEarnedTap,
    required this.onPatientsTap,
  });

  final int upcomingCount;
  final String completed;
  final String earned;
  final String patients;
  final VoidCallback onEarnedTap;
  final VoidCallback onPatientsTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Today',
          style: AppTextStyles.heading4.copyWith(
            color: AppColors.secondary,
            fontWeight: AppFonts.light,
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 16.h),
          decoration: BoxDecoration(
            color: AppColors.fieldFill,
            borderRadius: BorderRadius.circular(18.r),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _StatItem(
                    value: '$upcomingCount',
                    label: 'Upcoming',
                  ),
                ),
                const _StatDivider(),
                Expanded(
                  child: _StatItem(
                    value: completed,
                    label: 'Done',
                  ),
                ),
                const _StatDivider(),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onEarnedTap,
                    child: _StatItem(
                      value: earned,
                      label: 'Earned',
                      emphasize: true,
                    ),
                  ),
                ),
                const _StatDivider(),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onPatientsTap,
                    child: _StatItem(
                      value: patients,
                      label: 'Patients',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return VerticalDivider(
      width: 1.w,
      thickness: 1,
      color: AppColors.border,
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.value,
    required this.label,
    this.emphasize = false,
  });

  final String value;
  final String label;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(
            color: emphasize ? AppColors.primary : AppColors.secondary,
            fontSize: 18.sp,
            fontWeight: AppFonts.medium,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textMuted,
            fontSize: 11.sp,
          ),
        ),
      ],
    );
  }
}
