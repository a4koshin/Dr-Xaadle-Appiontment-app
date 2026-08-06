import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
import '../../../models/enums/appointment_status.dart';
import '../../../models/enums/payment_status.dart';
import '../../patient/patient_formatters.dart';
import '../../patient/widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorUpNextCard extends StatelessWidget {
  const DoctorUpNextCard({
    super.key,
    required this.appointment,
    required this.onChart,
    this.onStart,
  });

  final AppointmentModel appointment;
  final VoidCallback onChart;
  final VoidCallback? onStart;

  String get _patientName => appointment.patient?.fullName ?? 'Patient';

  String get _visitLabel {
    final age = appointment.patient?.age;
    final reason = appointment.symptoms.trim().isNotEmpty
        ? appointment.symptoms.trim()
        : 'Consultation';
    if (age != null) {
      return 'Age $age · $reason';
    }
    return reason;
  }

  bool get _isPaid => appointment.payment?.status == PaymentStatus.success;

  bool get _isWaiting => appointment.status == AppointmentStatus.pending;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(3.r),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 2,
                  ),
                ),
                child: DoctorAvatar(
                  name: _patientName,
                  seed: appointment.patientId,
                  imageUrl: appointment.patient?.avatarUrl,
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
                      _patientName,
                      style: AppTextStyles.heading4.copyWith(
                        color: AppColors.textOnSecondary,
                        fontSize: 17.sp,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      _visitLabel,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.heroMuted,
                        fontSize: 13.sp,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  _isWaiting ? 'Waiting' : 'Confirmed',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.primary,
                    fontSize: 13.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),
          Row(
            children: [
              _InfoItem(
                icon: AppIconly.time,
                label: formatHeroTime(appointment.scheduledAt),
              ),
              SizedBox(width: 20.w),
              const _InfoItem(icon: AppIconly.video, label: 'Video'),
              SizedBox(width: 20.w),
              _InfoItem(
                icon: AppIconly.wallet,
                label: _isPaid ? 'Paid' : 'Unpaid',
              ),
            ],
          ),
          SizedBox(height: 18.h),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52.h,
                  child: ElevatedButton(
                    onPressed: onChart,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      foregroundColor: AppColors.textOnSecondary,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(horizontal: 14.w),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      textStyle: AppTextStyles.button.copyWith(
                        fontSize: 15.sp,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(AppIconly.records, size: 18.sp),
                        SizedBox(width: 8.w),
                        const Text('Chart'),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: SizedBox(
                  height: 52.h,
                  child: ElevatedButton(
                    onPressed: onStart,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textOnPrimary,
                      disabledBackgroundColor:
                          AppColors.primary.withValues(alpha: 0.35),
                      disabledForegroundColor:
                          AppColors.textOnPrimary.withValues(alpha: 0.7),
                      elevation: 0,
                      padding: EdgeInsets.symmetric(horizontal: 14.w),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      textStyle: AppTextStyles.button.copyWith(
                        fontSize: 15.sp,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(AppIconly.videoBold, size: 18.sp),
                        SizedBox(width: 8.w),
                        const Text('Start'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16.sp, color: AppColors.textOnSecondary),
        SizedBox(width: 6.w),
        Text(
          label,
          style: AppTextStyles.label.copyWith(
            color: AppColors.textOnSecondary,
            fontSize: 14.sp,
          ),
        ),
      ],
    );
  }
}
