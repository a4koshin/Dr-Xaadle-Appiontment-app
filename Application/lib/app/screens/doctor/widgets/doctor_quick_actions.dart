import 'package:flutter/material.dart';

import '../../../design/app_fonts.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorQuickActions extends StatelessWidget {
  const DoctorQuickActions({
    super.key,
    required this.onSchedule,
    required this.onPatients,
    required this.onEarnings,
    required this.onMessages,
  });

  final VoidCallback onSchedule;
  final VoidCallback onPatients;
  final VoidCallback onEarnings;
  final VoidCallback onMessages;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Quick actions',
          style: AppTextStyles.heading4.copyWith(
            color: AppColors.secondary,
            fontWeight: AppFonts.light,
          ),
        ),
        SizedBox(height: 14.h),
        Row(
          children: [
            Expanded(
              child: _ActionItem(
                label: 'Schedule',
                icon: AppIconly.calendar,
                onTap: onSchedule,
              ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: _ActionItem(
                label: 'Patients',
                icon: AppIconly.person,
                onTap: onPatients,
              ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: _ActionItem(
                label: 'Reports',
                icon: Icons.insights_outlined,
                onTap: onEarnings,
              ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: _ActionItem(
                label: 'Messages',
                icon: AppIconly.message,
                onTap: onMessages,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionItem extends StatelessWidget {
  const _ActionItem({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Column(
        children: [
          Container(
            width: 52.w,
            height: 52.w,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 22.sp,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.secondary,
              fontSize: 12.sp,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
