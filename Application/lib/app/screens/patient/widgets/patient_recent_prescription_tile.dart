import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/prescription_model.dart';
import '../patient_formatters.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PatientRecentPrescriptionTile extends StatelessWidget {
  const PatientRecentPrescriptionTile({
    super.key,
    required this.prescription,
    required this.onTap,
  });

  final PrescriptionModel prescription;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dateLabel = prescription.createdAt != null
        ? formatShortDate(prescription.createdAt!)
        : null;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44.w,
                height: 44.h,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  AppIconly.prescription,
                  color: AppColors.primary,
                  size: 24.sp,
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prescription.diagnosis,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.secondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      dateLabel != null
                          ? '${prescription.medications.length} medication · $dateLabel'
                          : '${prescription.medications.length} medication',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                AppIconly.chevronRight,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
