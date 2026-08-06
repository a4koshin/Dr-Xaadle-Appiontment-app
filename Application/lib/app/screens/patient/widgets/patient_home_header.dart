import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../../l10n/app_localizations.dart';
import 'doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PatientHomeHeader extends StatelessWidget {
  const PatientHomeHeader({
    super.key,
    required this.fullName,
    required this.onNotificationTap,
    this.userId,
    this.avatarUrl,
    this.hasUnreadNotifications = false,
  });

  final String fullName;
  final VoidCallback onNotificationTap;
  final String? userId;
  final String? avatarUrl;
  final bool hasUnreadNotifications;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        DoctorAvatar(
          name: fullName,
          imageUrl: avatarUrl,
          size: 48.sp,
          backgroundColor: AppColors.primary,
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context).helloGreeting,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                fullName,
                style: AppTextStyles.heading4.copyWith(
                  color: AppColors.secondary,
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
