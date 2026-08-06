import 'package:flutter/material.dart';

import '../../../design/app_fonts.dart';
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
    this.showDivider = true,
  });

  final AppointmentModel appointment;
  final VoidCallback onTap;
  final VoidCallback? onJoin;
  final bool showDivider;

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
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 12.h),
            child: Row(
              children: [
                DoctorAvatar(
                name: _patientName,
                seed: appointment.patientId,
                imageUrl: appointment.patient?.avatarUrl,
                size: 44.sp,
              ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _patientName,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.secondary,
                          fontSize: 15.sp,
                          fontWeight: AppFonts.light,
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatHeroTime(appointment.scheduledAt),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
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
        if (showDivider)
          Divider(
            height: 1.h,
            thickness: 1,
            indent: 44.sp + 14.w,
            color: AppColors.border,
          ),
      ],
    );
  }
}
