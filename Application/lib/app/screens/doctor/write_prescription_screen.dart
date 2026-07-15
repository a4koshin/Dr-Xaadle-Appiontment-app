import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/prescription_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_text_field.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class WritePrescriptionScreen extends StatefulWidget {
  const WritePrescriptionScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<WritePrescriptionScreen> createState() =>
      _WritePrescriptionScreenState();
}

class _WritePrescriptionScreenState extends State<WritePrescriptionScreen> {
  final _diagnosisController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _frequencyController = TextEditingController();
  final _durationController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PrescriptionProvider>().clearPrescriptionDraft();
    });
  }

  @override
  void dispose() {
    _diagnosisController.dispose();
    _instructionsController.dispose();
    _nameController.dispose();
    _dosageController.dispose();
    _frequencyController.dispose();
    _durationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addMedication() {
    if (_nameController.text.trim().isEmpty ||
        _dosageController.text.trim().isEmpty ||
        _frequencyController.text.trim().isEmpty ||
        _durationController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fill in all medication fields.')),
      );
      return;
    }

    context.read<PrescriptionProvider>().addMedicationDraft(
          MedicationDraft(
            name: _nameController.text.trim(),
            dosage: _dosageController.text.trim(),
            frequency: _frequencyController.text.trim(),
            duration: _durationController.text.trim(),
            notes: _notesController.text.trim(),
          ),
        );

    _nameController.clear();
    _dosageController.clear();
    _frequencyController.clear();
    _durationController.clear();
    _notesController.clear();
  }

  Future<void> _submit() async {
    final prescriptionProvider = context.read<PrescriptionProvider>();
    prescriptionProvider.setDraftDiagnosis(_diagnosisController.text);
    prescriptionProvider.setDraftInstructions(_instructionsController.text);

    final success = await prescriptionProvider.createPrescription(
      widget.appointmentId,
    );

    if (!success || !mounted) {
      return;
    }

    AppRouter.goPrescriptionWriteReceipt(context, widget.appointmentId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Write prescription'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _diagnosisController,
                label: 'Diagnosis',
                hint: 'Enter diagnosis',
                maxLines: 2,
              ),
              SizedBox(height: 16.h),
              AppTextField(
                controller: _instructionsController,
                label: 'Instructions (optional)',
                hint: 'General instructions for the patient',
                maxLines: 3,
              ),
              SizedBox(height: 24.h),
              Text('Add medication', style: AppTextStyles.heading4),
              SizedBox(height: 12.h),
              AppTextField(
                controller: _nameController,
                label: 'Medication name',
                hint: 'e.g. Amoxicillin',
              ),
              SizedBox(height: 12.h),
              AppTextField(
                controller: _dosageController,
                label: 'Dosage',
                hint: 'e.g. 500mg',
              ),
              SizedBox(height: 12.h),
              AppTextField(
                controller: _frequencyController,
                label: 'Frequency',
                hint: 'e.g. Twice daily',
              ),
              SizedBox(height: 12.h),
              AppTextField(
                controller: _durationController,
                label: 'Duration',
                hint: 'e.g. 7 days',
              ),
              SizedBox(height: 12.h),
              AppTextField(
                controller: _notesController,
                label: 'Notes (optional)',
                hint: 'Take after meals',
              ),
              SizedBox(height: 12.h),
              AppButton(
                label: 'Add medication',
                variant: AppButtonVariant.outline,
                onPressed: _addMedication,
              ),
              SizedBox(height: 20.h),
              Consumer<PrescriptionProvider>(
                builder: (context, prescriptionProvider, child) {
                  if (prescriptionProvider.draftMedications.isEmpty) {
                    return Text(
                      'No medications added yet.',
                      style: AppTextStyles.bodySmall,
                    );
                  }

                  return Column(
                    children: List.generate(
                      prescriptionProvider.draftMedications.length,
                      (index) {
                        final med =
                            prescriptionProvider.draftMedications[index];
                        return Container(
                          margin: EdgeInsets.only(bottom: 8.h),
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: AppColors.fieldFill,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${med.name} — ${med.dosage}, ${med.frequency}',
                                  style: AppTextStyles.bodySmall,
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  prescriptionProvider.removeMedicationDraft(
                                    index,
                                  );
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
              SizedBox(height: 20.h),
              Consumer<PrescriptionProvider>(
                builder: (context, prescriptionProvider, child) {
                  if (prescriptionProvider.errorMessage != null) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: 16.h),
                      child: AppErrorBox(
                        message: prescriptionProvider.errorMessage!,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              Consumer<PrescriptionProvider>(
                builder: (context, prescriptionProvider, child) {
                  return AppButton(
                    label: 'Submit prescription',
                    isLoading: prescriptionProvider.isLoading,
                    onPressed: prescriptionProvider.isLoading ? null : _submit,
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
