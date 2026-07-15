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
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
            padding: EdgeInsets.all(20.w),
            children: [
              if (prescriptionProvider.errorMessage != null)
                Padding(
                  padding: EdgeInsets.only(bottom: 16.h),
                  child: AppErrorBox(
                    message: prescriptionProvider.errorMessage!,
                  ),
                ),
              Text('Diagnosis', style: AppTextStyles.caption),
              SizedBox(height: 4.h),
              Text(prescription.diagnosis, style: AppTextStyles.heading4),
              if (prescription.instructions != null &&
                  prescription.instructions!.isNotEmpty) ...[
                SizedBox(height: 20.h),
                Text('Instructions', style: AppTextStyles.caption),
                SizedBox(height: 4.h),
                Text(
                  prescription.instructions!,
                  style: AppTextStyles.body,
                ),
              ],
              SizedBox(height: 24.h),
              Text('Medications', style: AppTextStyles.heading4),
              SizedBox(height: 12.h),
              ...prescription.medications.map((medication) {
                return Container(
                  margin: EdgeInsets.only(bottom: 10.h),
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(medication.name, style: AppTextStyles.label),
                      SizedBox(height: 6.h),
                      Text(
                        '${medication.dosage} • ${medication.frequency} • ${medication.duration}',
                        style: AppTextStyles.bodySmall,
                      ),
                      if (medication.notes != null &&
                          medication.notes!.isNotEmpty) ...[
                        SizedBox(height: 6.h),
                        Text(medication.notes!, style: AppTextStyles.caption),
                      ],
                    ],
                  ),
                );
              }),
              SizedBox(height: 24.h),
              AppButton(
                label: 'Download PDF',
                icon: AppIconly.download,
                isLoading: prescriptionProvider.isDownloadingPdf,
                onPressed: prescriptionProvider.isDownloadingPdf
                    ? null
                    : _downloadPdf,
              ),
              SizedBox(height: 12.h),
              Consumer<RenewalProvider>(
                builder: (context, renewalProvider, child) {
                  final hasPending = renewalProvider.hasPendingRequestFor(
                    prescription.id,
                  );

                  if (hasPending) {
                    return Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        vertical: 14.h,
                        horizontal: 16.w,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            AppIconly.time,
                            size: 18.sp,
                            color: AppColors.warning,
                          ),
                          SizedBox(width: 8.w),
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
