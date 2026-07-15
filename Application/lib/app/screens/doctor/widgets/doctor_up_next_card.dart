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

  String get _statusLabel {
    return appointment.status == AppointmentStatus.pending
        ? 'Waiting'
        : 'Confirmed';
  }

  bool get _isWaiting => appointment.status == AppointmentStatus.pending;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DoctorAvatar(
                name: _patientName,
                imageUrl: null,
                size: 44.sp,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _patientName,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.secondary,
                        fontSize: 15.sp,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      _visitLabel,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 12.sp,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10.w,
                  vertical: 5.h,
                ),
                decoration: BoxDecoration(
                  color: _isWaiting
                      ? AppColors.warningLight
                      : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  _statusLabel,
                  style: AppTextStyles.caption.copyWith(
                    color: _isWaiting
                        ? AppColors.warning
                        : AppColors.primaryDark,
                    fontSize: 11.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              _InfoChip(
                icon: AppIconly.time,
                label: formatHeroTime(appointment.scheduledAt),
              ),
              SizedBox(width: 16.w),
              const _InfoChip(icon: AppIconly.videoBold, label: 'Video'),
              SizedBox(width: 16.w),
              _InfoChip(
                icon: AppIconly.wallet,
                label: _isPaid ? 'Paid' : 'Unpaid',
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onChart,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: AppColors.secondary,
                    side: const BorderSide(color: AppColors.divider),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIconly.records, size: 16.sp),
                      SizedBox(width: 8.w),
                      Text(
                        'Chart',
                        style: AppTextStyles.button.copyWith(
                          color: AppColors.secondary,
                          fontSize: 14.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: onStart,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textOnPrimary,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.35),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIconly.videoBold, size: 16.sp),
                      SizedBox(width: 8.w),
                      Text(
                        'Start',
                        style: AppTextStyles.button.copyWith(
                          fontSize: 14.sp,
                        ),
                      ),
                    ],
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

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14.sp, color: AppColors.textMuted),
        SizedBox(width: 4.w),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
            fontSize: 11.sp,
          ),
        ),
      ],
    );
  }
}
