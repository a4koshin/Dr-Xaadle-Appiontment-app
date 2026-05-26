import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/prescriptionController.dart';
import '../../app/theme/appColors.dart';

class WritePrescriptionPage extends StatefulWidget {
  const WritePrescriptionPage({super.key});

  @override
  State<WritePrescriptionPage> createState() => _WritePrescriptionPageState();
}

class _WritePrescriptionPageState extends State<WritePrescriptionPage> {
  final PrescriptionController _prescriptionController =
      Get.find<PrescriptionController>();
  final String? appointmentId = Get.arguments as String?;

  final _formKey = GlobalKey<FormState>();
  final _diagnosisController = TextEditingController();
  final _instructionsController = TextEditingController();

  // Medication form
  final _medNameController = TextEditingController();
  final _medDosageController = TextEditingController();
  final _medFrequencyController = TextEditingController();
  final _medDurationController = TextEditingController();
  final _medNotesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _prescriptionController.clearPrescriptionForm();
  }

  @override
  void dispose() {
    _diagnosisController.dispose();
    _instructionsController.dispose();
    _medNameController.dispose();
    _medDosageController.dispose();
    _medFrequencyController.dispose();
    _medDurationController.dispose();
    _medNotesController.dispose();
    super.dispose();
  }

  void _addMedication() {
    _prescriptionController.setMedicationName(_medNameController.text.trim());
    _prescriptionController.setMedicationDosage(
      _medDosageController.text.trim(),
    );
    _prescriptionController.setMedicationFrequency(
      _medFrequencyController.text.trim(),
    );
    _prescriptionController.setMedicationDuration(
      _medDurationController.text.trim(),
    );
    _prescriptionController.setMedicationNotes(_medNotesController.text.trim());

    _prescriptionController.addMedication();

    // Clear fields
    _medNameController.clear();
    _medDosageController.clear();
    _medFrequencyController.clear();
    _medDurationController.clear();
    _medNotesController.clear();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      if (_prescriptionController.medications.isEmpty) {
        Get.snackbar(
          'Error',
          'Add at least one medication.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.error,
          colorText: AppColors.white,
        );
        return;
      }

      _prescriptionController.setDiagnosis(_diagnosisController.text.trim());
      _prescriptionController.setInstructions(
        _instructionsController.text.trim(),
      );

      _prescriptionController.createPrescription(appointmentId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Get.back(),
          child: const Icon(
            Icons.arrow_back_ios_rounded,
            color: AppColors.dark,
            size: 20,
          ),
        ),
        title: Text(
          'Write Prescription',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Diagnosis
              _buildLabel('Diagnosis *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _diagnosisController,
                maxLines: 3,
                style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
                decoration: const InputDecoration(
                  hintText: 'Enter diagnosis...',
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Diagnosis is required';
                  }
                  if (value.length < 5) {
                    return 'Please provide more detail';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // Instructions
              _buildLabel('Instructions (optional)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _instructionsController,
                maxLines: 3,
                style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
                decoration: const InputDecoration(
                  hintText: 'Additional instructions for the patient...',
                  alignLabelWithHint: true,
                ),
              ),

              const SizedBox(height: 24),

              // Medications section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Medications',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  Obx(
                    () => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_prescriptionController.medications.length} added',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Added medications list
              Obx(() {
                if (_prescriptionController.medications.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Column(
                  children: [
                    ..._prescriptionController.medications.asMap().entries.map(
                      (entry) => _buildAddedMedication(entry.value, entry.key),
                    ),
                    const SizedBox(height: 16),
                  ],
                );
              }),

              // Add medication form
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add Medication',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Name
                    _buildMedField(
                      controller: _medNameController,
                      hint: 'Medication name',
                      icon: Icons.medication_rounded,
                    ),
                    const SizedBox(height: 12),

                    // Dosage
                    _buildMedField(
                      controller: _medDosageController,
                      hint: 'Dosage (e.g. 500mg)',
                      icon: Icons.colorize_rounded,
                    ),
                    const SizedBox(height: 12),

                    // Frequency
                    _buildMedField(
                      controller: _medFrequencyController,
                      hint: 'Frequency (e.g. 3 times daily)',
                      icon: Icons.repeat_rounded,
                    ),
                    const SizedBox(height: 12),

                    // Duration
                    _buildMedField(
                      controller: _medDurationController,
                      hint: 'Duration (e.g. 7 days)',
                      icon: Icons.timer_outlined,
                    ),
                    const SizedBox(height: 12),

                    // Notes
                    _buildMedField(
                      controller: _medNotesController,
                      hint: 'Notes (optional)',
                      icon: Icons.notes_rounded,
                    ),

                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _addMedication,
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: Text(
                          'Add Medication',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          side: const BorderSide(color: AppColors.primary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Error message
              Obx(() {
                if (_prescriptionController.errorMessage.value.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.error.withOpacity(0.3)),
                  ),
                  child: Text(
                    _prescriptionController.errorMessage.value,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.error,
                    ),
                  ),
                );
              }),

              // Submit button
              Obx(
                () => ElevatedButton(
                  onPressed: _prescriptionController.isSubmitting.value
                      ? null
                      : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size(double.infinity, 54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
                  ),
                  child: _prescriptionController.isSubmitting.value
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.white,
                            ),
                          ),
                        )
                      : Text(
                          'Send Prescription',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddedMedication(Map<String, dynamic> med, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.medication_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  med['name'] ?? '',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.dark,
                  ),
                ),
                Text(
                  '${med['dosage']} • ${med['frequency']} • ${med['duration']}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _prescriptionController.removeMedication(index),
            child: const Icon(
              Icons.close_rounded,
              color: AppColors.error,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.textHint, size: 18),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.dark,
      ),
    );
  }
}
