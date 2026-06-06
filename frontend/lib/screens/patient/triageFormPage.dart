import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../controllers/appointmentController.dart';
import '../../controllers/doctorController.dart';
import '../../controllers/healthProfileController.dart';
import '../../app/theme/appColors.dart';
import '../../app/theme/appIcons.dart';

class TriageFormPage extends StatefulWidget {
  const TriageFormPage({super.key});

  @override
  State<TriageFormPage> createState() => _TriageFormPageState();
}

class _TriageFormPageState extends State<TriageFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _symptomsController = TextEditingController();
  final _durationController = TextEditingController();
  final _notesController = TextEditingController();

  final AppointmentController _appointmentController =
      Get.find<AppointmentController>();
  final DoctorController _doctorController = Get.find<DoctorController>();
  final HealthProfileController _healthProfileController =
      Get.find<HealthProfileController>();

  int _severity = 5;

  @override
  void initState() {
    super.initState();
    _prefillHealthNotes();
  }

  Future<void> _prefillHealthNotes() async {
    if (_healthProfileController.profile.value == null) {
      await _healthProfileController.fetchProfile();
    }
    final summary = _healthProfileController.profile.value?.triageSummary;
    if (summary != null &&
        summary.isNotEmpty &&
        _notesController.text.isEmpty &&
        mounted) {
      setState(() => _notesController.text = summary);
    }
  }

  @override
  void dispose() {
    _symptomsController.dispose();
    _durationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      _appointmentController.setSymptoms(_symptomsController.text.trim());
      _appointmentController.setSeverity(_severity);
      _appointmentController.setDuration(_durationController.text.trim());
      _appointmentController.setNotes(_notesController.text.trim());

      _appointmentController.createAppointment(
        scheduledAt: _doctorController.selectedSlot.value,
      );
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
            AppIcons.back,
            color: AppColors.dark,
            size: 20,
          ),
        ),
        title: Text(
          'Describe Symptoms',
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
              // Info banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      AppIcons.info,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'This information helps the doctor prepare for your consultation.',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.primary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Symptoms
              _buildLabel('What are your symptoms? *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _symptomsController,
                maxLines: 4,
                style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
                decoration: const InputDecoration(
                  hintText: 'Describe your symptoms in detail...',
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please describe your symptoms';
                  }
                  if (value.length < 5) {
                    return 'Please provide more detail';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              // Severity
              _buildLabel('Severity Level *'),
              const SizedBox(height: 4),
              Text(
                'How severe are your symptoms? (1 = mild, 10 = severe)',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Mild',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _getSeverityColor(
                              _severity,
                            ).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$_severity / 10',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _getSeverityColor(_severity),
                            ),
                          ),
                        ),
                        Text(
                          'Severe',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _severity.toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      activeColor: _getSeverityColor(_severity),
                      inactiveColor: _getSeverityColor(
                        _severity,
                      ).withOpacity(0.2),
                      onChanged: (value) {
                        setState(() => _severity = value.toInt());
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Duration
              _buildLabel('How long have you had these symptoms? *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _durationController,
                style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
                decoration: const InputDecoration(
                  hintText: 'e.g. 3 days, 1 week, 2 hours',
                  prefixIcon: Icon(
                    AppIcons.timer,
                    color: AppColors.textHint,
                    size: 20,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the duration';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              // Additional notes
              _buildLabel('Additional Notes (optional)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                style: GoogleFonts.inter(fontSize: 14, color: AppColors.dark),
                decoration: const InputDecoration(
                  hintText:
                      'Any medications you are taking, allergies, or other relevant information...',
                  alignLabelWithHint: true,
                ),
              ),

              const SizedBox(height: 32),

              // Error message
              Obx(() {
                if (_appointmentController.errorMessage.value.isEmpty) {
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
                    _appointmentController.errorMessage.value,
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
                  onPressed: _appointmentController.isSubmitting.value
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
                  child: _appointmentController.isSubmitting.value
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
                          'Continue to Payment',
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

  Color _getSeverityColor(int severity) {
    if (severity <= 3) return AppColors.success;
    if (severity <= 6) return AppColors.warning;
    return AppColors.error;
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
