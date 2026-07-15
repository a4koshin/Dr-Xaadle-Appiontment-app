import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
import '../../patient/patient_formatters.dart';
import '../../patient/widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorAppointmentTile extends StatelessWidget {
  const DoctorAppointmentTile({
    super.key,
    required this.appointment,
    required this.onTap,
    this.onJoin,
  });

  final AppointmentModel appointment;
  final VoidCallback onTap;
  final VoidCallback? onJoin;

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

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              DoctorAvatar(name: _patientName, size: 44.sp),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _patientName,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.secondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      _visitLabel,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatHeroTime(appointment.scheduledAt),
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.secondary,
                      fontSize: 13.sp,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Material(
                    color: AppColors.primaryLight,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: onJoin ?? onTap,
                      customBorder: const CircleBorder(),
                      child: Padding(
                        padding: EdgeInsets.all(6.w),
                        child: Icon(
                          AppIconly.videoBold,
                          size: 16.sp,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
