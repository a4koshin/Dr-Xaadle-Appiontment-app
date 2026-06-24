import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/medication_model.dart';
import '../../../models/prescription_model.dart';

class PatientRecentPrescriptionsTable extends StatelessWidget {
  const PatientRecentPrescriptionsTable({
    super.key,
    required this.prescription,
    required this.onTap,
    this.showChevron = false,
  });

  final PrescriptionModel prescription;
  final VoidCallback onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final medications = prescription.medications;

    if (medications.isEmpty) {
      return Text(
        'No medications listed.',
        style: AppTextStyles.bodySmall.copyWith(
          color: AppColors.textMuted,
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            for (var i = 0; i < medications.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _MedicationRow(
                medication: medications[i],
                showChevron: showChevron && i == medications.length - 1,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MedicationRow extends StatelessWidget {
  const _MedicationRow({
    required this.medication,
    this.showChevron = false,
  });

  final MedicationModel medication;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            AppIconly.medicines,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                medication.name,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.secondary,
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '${medication.dosage} · ${medication.frequency}',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (showChevron)
          const Icon(
            AppIconly.chevronRight,
            color: AppColors.textMuted,
            size: 18,
          ),
      ],
    );
  }
}
