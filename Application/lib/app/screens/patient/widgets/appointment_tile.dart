import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
import '../../../models/enums/appointment_status.dart';
import '../../../models/enums/payment_status.dart';
import '../patient_formatters.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AppointmentTile extends StatelessWidget {
  const AppointmentTile({
    super.key,
    required this.appointment,
    required this.doctorName,
    required this.isUpcoming,
    required this.onTap,
    this.onJoin,
  });

  final AppointmentModel appointment;
  final String doctorName;
  final bool isUpcoming;
  final VoidCallback onTap;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final visitTitle = appointment.symptoms.trim().isNotEmpty
        ? appointment.symptoms.trim()
        : 'General consultation';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 14.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _VideoIconBox(isUpcoming: isUpcoming),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visitTitle,
                        style: AppTextStyles.label.copyWith(
                          fontSize: 15.sp,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        '$doctorName · Video consultation',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                _StatusPill(
                  appointment: appointment,
                  isUpcoming: isUpcoming,
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: 14.h),
              child: Divider(height: 1.h, color: AppColors.border),
            ),
            Row(
              children: [
                Icon(
                  AppIconly.calendar,
                  size: 15.sp,
                  color: AppColors.textMuted,
                ),
                SizedBox(width: 6.w),
                Text(
                  isUpcoming
                      ? formatScheduleDayLabel(appointment.scheduledAt)
                      : formatVisitDate(appointment.scheduledAt),
                  style: AppTextStyles.bodySmall.copyWith(
                  ),
                ),
                SizedBox(width: 16.w),
                Icon(
                  AppIconly.time,
                  size: 15.sp,
                  color: AppColors.textMuted,
                ),
                SizedBox(width: 6.w),
                Text(
                  formatHeroTime(appointment.scheduledAt),
                  style: AppTextStyles.bodySmall.copyWith(
                  ),
                ),
                const Spacer(),
                if (isUpcoming && onJoin != null && _canJoin(appointment))
                  _JoinButton(onPressed: onJoin!),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static bool _canJoin(AppointmentModel appointment) {
    if (appointment.status != AppointmentStatus.approved) {
      return false;
    }

    final payment = appointment.payment;
    if (payment == null || payment.status != PaymentStatus.success) {
      return false;
    }

    final diff = appointment.scheduledAt.difference(DateTime.now()).inMinutes;
    return diff <= 15 && diff >= -60;
  }
}

class _VideoIconBox extends StatelessWidget {
  const _VideoIconBox({required this.isUpcoming});

  final bool isUpcoming;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44.w,
      height: 44.h,
      decoration: BoxDecoration(
        color: isUpcoming
            ? AppColors.primaryLight
            : AppColors.fieldFill,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Icon(
        AppIconly.video,
        size: 22.sp,
        color: isUpcoming ? AppColors.primary : AppColors.secondary,
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.appointment,
    required this.isUpcoming,
  });

  final AppointmentModel appointment;
  final bool isUpcoming;

  @override
  Widget build(BuildContext context) {
    if (isUpcoming) {
      final countdownMs =
          appointment.scheduledAt.difference(DateTime.now()).inMilliseconds;
      final label = formatAppointmentTimeRemaining(
        countdownMs > 0 ? countdownMs : 0,
      );

      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.primaryDark,
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_rounded,
            size: 14.sp,
            color: AppColors.textSecondary,
          ),
          SizedBox(width: 4.w),
          Text(
            _pastLabel(appointment.status),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  static String _pastLabel(AppointmentStatus status) {
    if (status == AppointmentStatus.completed) return 'Done';
    if (status == AppointmentStatus.cancelled) return 'Cancelled';
    if (status == AppointmentStatus.declined) return 'Declined';
    if (status == AppointmentStatus.expired) return 'Expired';
    return 'Done';
  }
}

class _JoinButton extends StatelessWidget {
  const _JoinButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                AppIconly.videoBold,
                size: 16.sp,
                color: AppColors.textOnPrimary,
              ),
              SizedBox(width: 6.w),
              Text(
                'Join',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.textOnPrimary,
                  fontSize: 13.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
