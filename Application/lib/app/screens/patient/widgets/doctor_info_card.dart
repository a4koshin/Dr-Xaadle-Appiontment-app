import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/doctor_model.dart';
import 'doctor_avatar.dart';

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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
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
                size: 72,
                backgroundColor: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.fullName ?? 'Doctor',
                    style: AppTextStyles.heading4,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    doctor.specialization,
                    style: AppTextStyles.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        AppIconly.starBold,
                        color: AppColors.warning,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        doctor.rating.toStringAsFixed(1),
                        style: AppTextStyles.label,
                      ),
                      if (showFee) ...[
                        const SizedBox(width: 12),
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
