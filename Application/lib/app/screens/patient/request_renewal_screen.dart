import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/prescription_provider.dart';
import '../../state/renewal_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_text_field.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class RequestRenewalScreen extends StatefulWidget {
  const RequestRenewalScreen({super.key, required this.prescriptionId});

  final String prescriptionId;

  @override
  State<RequestRenewalScreen> createState() => _RequestRenewalScreenState();
}

class _RequestRenewalScreenState extends State<RequestRenewalScreen> {
  final _symptomsController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _symptomsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _buildPatientNote() {
    final symptoms = _symptomsController.text.trim();
    final notes = _notesController.text.trim();

    final parts = <String>[];
    if (symptoms.isNotEmpty) {
      parts.add('Symptoms: $symptoms');
    }
    if (notes.isNotEmpty) {
      parts.add('Notes: $notes');
    }

    if (parts.isEmpty) {
      return null;
    }
    return parts.join('\n\n');
  }

  Future<void> _submit() async {
    if (_symptomsController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe your current symptoms.')),
      );
      return;
    }

    final provider = context.read<RenewalProvider>();
    final success = await provider.submitRenewal(
      prescriptionId: widget.prescriptionId,
      patientNote: _buildPatientNote(),
    );

    if (!mounted) {
      return;
    }

    if (success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Renewal request sent. The doctor will review it shortly.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prescription = context.watch<PrescriptionProvider>().currentPrescription;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Request renewal')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (prescription != null) ...[
                Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        AppIconly.prescription,
                        color: AppColors.primary,
                        size: 20.sp,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              prescription.diagnosis,
                              style: AppTextStyles.label.copyWith(
                                color: AppColors.secondary,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              prescription.medications
                                  .map((m) => '${m.name} ${m.dosage}')
                                  .join(', '),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20.h),
              ],
              Text(
                'Tell the doctor why you need this prescription renewed. They will review your request and issue a new prescription if approved.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 20.h),
              AppTextField(
                controller: _symptomsController,
                label: 'Current symptoms',
                hint: 'How are you feeling now?',
                maxLines: 3,
              ),
              SizedBox(height: 16.h),
              AppTextField(
                controller: _notesController,
                label: 'Additional notes (optional)',
                hint: 'Anything else the doctor should know',
                maxLines: 3,
              ),
              SizedBox(height: 24.h),
              Consumer<RenewalProvider>(
                builder: (context, renewalProvider, child) {
                  if (renewalProvider.errorMessage == null) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: AppErrorBox(message: renewalProvider.errorMessage!),
                  );
                },
              ),
              Consumer<RenewalProvider>(
                builder: (context, renewalProvider, child) {
                  return AppButton(
                    label: 'Submit request',
                    isLoading: renewalProvider.isSubmitting,
                    onPressed: renewalProvider.isSubmitting ? null : _submit,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
