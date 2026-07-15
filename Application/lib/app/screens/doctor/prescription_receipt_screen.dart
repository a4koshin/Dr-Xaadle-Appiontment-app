import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/prescription_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
            padding: EdgeInsets.all(20.w),
            children: [
              if (prescriptionProvider.errorMessage != null)
                Padding(
                  padding: EdgeInsets.only(bottom: 16.h),
                  child: AppErrorBox(
                    message: prescriptionProvider.errorMessage!,
                  ),
                ),
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: AppColors.success),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                    ),
                    SizedBox(width: 12.w),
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
              SizedBox(height: 24.h),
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
              Text('Medications issued', style: AppTextStyles.heading4),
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
            ],
          );
        },
      ),
    );
  }
}
