import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/prescription_provider.dart';
import '../../state/renewal_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';

class PrescriptionDetailScreen extends StatefulWidget {
  const PrescriptionDetailScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<PrescriptionDetailScreen> createState() =>
      _PrescriptionDetailScreenState();
}

class _PrescriptionDetailScreenState extends State<PrescriptionDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PrescriptionProvider>().loadPrescription(
            widget.appointmentId,
          );
      context.read<RenewalProvider>().loadMyRequests();
    });
  }

  Future<void> _downloadPdf() async {
    final prescriptionProvider = context.read<PrescriptionProvider>();
    final success = await prescriptionProvider.downloadPdf(widget.appointmentId);

    if (!success || !mounted) {
      return;
    }

    final bytes = prescriptionProvider.pdfBytes;
    if (bytes == null) {
      return;
    }

    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'prescription-${widget.appointmentId}.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Prescription'),
      ),
      body: Consumer<PrescriptionProvider>(
        builder: (context, prescriptionProvider, child) {
          if (prescriptionProvider.isLoading &&
              prescriptionProvider.currentPrescription == null) {
            return const AppLoadingSpinner(message: 'Loading prescription...');
          }

          final prescription = prescriptionProvider.currentPrescription;
          if (prescription == null) {
            return Center(
              child: Text(
                prescriptionProvider.errorMessage ?? 'Prescription not found.',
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
              Text('Medications', style: AppTextStyles.heading4),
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
              const SizedBox(height: 24),
              AppButton(
                label: 'Download PDF',
                icon: AppIconly.download,
                isLoading: prescriptionProvider.isDownloadingPdf,
                onPressed: prescriptionProvider.isDownloadingPdf
                    ? null
                    : _downloadPdf,
              ),
              const SizedBox(height: 12),
              Consumer<RenewalProvider>(
                builder: (context, renewalProvider, child) {
                  final hasPending = renewalProvider.hasPendingRequestFor(
                    prescription.id,
                  );

                  if (hasPending) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            AppIconly.time,
                            size: 18,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Renewal request pending',
                            style: AppTextStyles.label.copyWith(
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return AppButton(
                    label: 'Request renewal',
                    variant: AppButtonVariant.outline,
                    onPressed: () {
                      AppRouter.goRequestRenewal(context, prescription.id);
                    },
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
