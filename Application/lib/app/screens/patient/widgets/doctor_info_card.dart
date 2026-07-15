import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/doctor_model.dart';
import 'doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorInfoCard extends StatelessWidget {
  const DoctorInfoCard({
    super.key,
    required this.doctor,
    this.onTap,
    this.showFee = true,
  });

  final DoctorModel doctor;
  final VoidCallback? onTap;
  final bool showFee;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            DoctorAvatar(
                name: doctor.fullName ?? 'Doctor',
                imageUrl: doctor.avatarUrl,
                size: 72.sp,
                backgroundColor: AppColors.fieldFill,
                borderRadius: BorderRadius.circular(12.r),
              ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.fullName ?? 'Doctor',
                    style: AppTextStyles.heading4,
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    doctor.specialization,
                    style: AppTextStyles.bodySmall,
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      Icon(
                        AppIconly.starBold,
                        color: AppColors.warning,
                        size: 18.sp,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        doctor.rating.toStringAsFixed(1),
                        style: AppTextStyles.label,
                      ),
                      if (showFee) ...[
                        SizedBox(width: 12.w),
                        Text(
                          '\$${doctor.consultationFee.toStringAsFixed(0)}',
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(
                AppIconly.chevronRight,
                color: AppColors.textMuted,
              ),
          ],
        ),
      ),
    );
  }
}
