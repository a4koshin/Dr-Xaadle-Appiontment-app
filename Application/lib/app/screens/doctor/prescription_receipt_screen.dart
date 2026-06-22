import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/prescription_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';

class PrescriptionReceiptScreen extends StatefulWidget {
  const PrescriptionReceiptScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<PrescriptionReceiptScreen> createState() =>
      _PrescriptionReceiptScreenState();
}

class _PrescriptionReceiptScreenState extends State<PrescriptionReceiptScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PrescriptionProvider>().loadPrescription(
            widget.appointmentId,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Prescription receipt'),
      ),
      body: Consumer<PrescriptionProvider>(
        builder: (context, prescriptionProvider, child) {
          if (prescriptionProvider.isLoading &&
              prescriptionProvider.currentPrescription == null) {
            return const AppLoadingSpinner(
              message: 'Loading prescription...',
            );
          }

          final prescription = prescriptionProvider.currentPrescription;
          if (prescription == null) {
            return Center(
              child: Text(
                prescriptionProvider.errorMessage ??
                    'Prescription not found.',
                style: AppTextStyles.bodySmall,
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (prescriptionProvider.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: AppErrorBox(
                    message: prescriptionProvider.errorMessage!,
                  ),
                ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.success),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Prescription issued successfully',
                        style: AppTextStyles.label.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Diagnosis', style: AppTextStyles.caption),
              const SizedBox(height: 4),
              Text(prescription.diagnosis, style: AppTextStyles.heading4),
              if (prescription.instructions != null &&
                  prescription.instructions!.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('Instructions', style: AppTextStyles.caption),
                const SizedBox(height: 4),
                Text(
                  prescription.instructions!,
                  style: AppTextStyles.body,
                ),
              ],
              const SizedBox(height: 24),
              Text('Medications issued', style: AppTextStyles.heading4),
              const SizedBox(height: 12),
              ...prescription.medications.map((medication) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(medication.name, style: AppTextStyles.label),
                      const SizedBox(height: 6),
                      Text(
                        '${medication.dosage} • ${medication.frequency} • ${medication.duration}',
                        style: AppTextStyles.bodySmall,
                      ),
                      if (medication.notes != null &&
                          medication.notes!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(medication.notes!, style: AppTextStyles.caption),
                      ],
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
