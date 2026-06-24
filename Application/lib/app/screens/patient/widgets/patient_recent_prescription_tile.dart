import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/prescription_model.dart';
import '../patient_formatters.dart';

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
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  AppIconly.prescription,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prescription.diagnosis,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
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
