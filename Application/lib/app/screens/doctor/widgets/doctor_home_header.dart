import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../patient/widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

String greetingForHour(int hour) {
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

String formatDashboardDate(DateTime date) {
  const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final weekday = weekdays[date.weekday - 1];
  final month = months[date.month - 1];
  return '$weekday, $month ${date.day}';
}

class DoctorHomeHeader extends StatelessWidget {
  const DoctorHomeHeader({
    super.key,
    required this.doctorName,
    required this.onNotificationTap,
    this.onAvatarTap,
    this.avatarUrl,
    this.hasUnreadNotifications = false,
  });

  final String doctorName;
  final VoidCallback onNotificationTap;
  final VoidCallback? onAvatarTap;
  final String? avatarUrl;
  final bool hasUnreadNotifications;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Row(
      children: [
        GestureDetector(
          onTap: onAvatarTap,
          child: DoctorAvatar(
            name: doctorName,
            imageUrl: avatarUrl,
            size: 48.sp,
            backgroundColor: AppColors.primary,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greetingForHour(now.hour),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 13.sp,
                ),
              ),
              Text(
                doctorName,
                style: AppTextStyles.heading4.copyWith(
                  color: AppColors.secondary,
                  fontSize: 18.sp,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 2.h),
              Text(
                formatDashboardDate(now),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 12.sp,
                ),
              ),
            ],
          ),
        ),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
            side: const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            onTap: onNotificationTap,
            borderRadius: BorderRadius.circular(12.r),
            child: SizedBox(
              width: 44.w,
              height: 44.h,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    AppIconly.notification,
                    color: AppColors.secondary,
                    size: 22.sp,
                  ),
                  if (hasUnreadNotifications)
                    Positioned(
                      top: 10,
                      right: 11,
                      child: Container(
                        width: 8.w,
                        height: 8.h,
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
