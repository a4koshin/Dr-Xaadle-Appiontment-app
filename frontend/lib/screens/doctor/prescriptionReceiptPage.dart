import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../controllers/prescriptionController.dart';
import '../../controllers/appointmentController.dart';
import '../../data/models/prescriptionModel.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';

class PrescriptionReceiptPage extends StatelessWidget {
  const PrescriptionReceiptPage({super.key});

  @override
  Widget build(BuildContext context) {
    final prescriptionCtrl = Get.find<PrescriptionController>();
    final appointmentCtrl = Get.find<AppointmentController>();

    final prescription = prescriptionCtrl.prescription.value;
    final appointment = appointmentCtrl.selectedAppointment.value;

    if (prescription == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 48, color: AppColors.textHint),
              const SizedBox(height: 12),
              Text(
                'Receipt not available.',
                style: GoogleFonts.inter(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Get.offAllNamed(AppRoutes.doctorHome),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Go Home'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Prescription Sent',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.offAllNamed(AppRoutes.doctorHome),
            child: Text(
              'Done',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Success banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              decoration: BoxDecoration(
                color: AppColors.dark,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: AppColors.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Prescription Sent!',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    appointment != null
                        ? 'Sent to ${appointment.patient?.fullName ?? 'patient'}'
                        : 'Prescription delivered to the patient',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.white.withOpacity(0.6),
                    ),
                  ),
                  if (appointment != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('EEEE, MMM d, yyyy')
                          .format(appointment.scheduledAt),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.white.withOpacity(0.45),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Prescription receipt card
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.dark.withOpacity(0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Receipt header strip
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.description_rounded,
                            color: AppColors.white, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Medical Prescription',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white,
                            ),
                          ),
                        ),
                        Text(
                          DateFormat('MMM d, yyyy').format(prescription.createdAt),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.white.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Diagnosis
                        _buildReceiptSection(
                          icon: Icons.medical_information_outlined,
                          label: 'Diagnosis',
                          child: Text(
                            prescription.diagnosis,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: AppColors.dark,
                              height: 1.5,
                            ),
                          ),
                        ),

                        // Instructions
                        if (prescription.instructions != null) ...[
                          const SizedBox(height: 16),
                          const Divider(color: AppColors.border, height: 1),
                          const SizedBox(height: 16),
                          _buildReceiptSection(
                            icon: Icons.info_outline_rounded,
                            label: 'Instructions',
                            child: Text(
                              prescription.instructions!,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: AppColors.dark,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 16),
                        const Divider(color: AppColors.border, height: 1),
                        const SizedBox(height: 16),

                        // Medications
                        _buildReceiptSection(
                          icon: Icons.medication_rounded,
                          label: 'Medications (${prescription.medications.length})',
                          child: Column(
                            children: prescription.medications
                                .asMap()
                                .entries
                                .map((e) => _buildMedicationRow(
                                    e.key, e.value, prescription.medications.length))
                                .toList(),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Dashed divider (receipt tear line)
                  _buildDashedDivider(),

                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_rounded,
                            color: AppColors.success, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Prescription ID: ${prescription.id.substring(0, 8).toUpperCase()}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Done button
            ElevatedButton(
              onPressed: () => Get.offAllNamed(AppRoutes.doctorHome),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Back to Home',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptSection({
    required IconData icon,
    required String label,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textHint,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _buildMedicationRow(
      int index, MedicationModel med, int total) {
    final isLast = index == total - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      med.name,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _chip(Icons.colorize_rounded, med.dosage),
                        _chip(Icons.repeat_rounded, med.frequency),
                        _chip(Icons.hourglass_bottom_outlined, med.duration),
                      ],
                    ),
                    if (med.notes != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        med.notes!,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          const Divider(color: AppColors.border, height: 1),
      ],
    );
  }

  Widget _chip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: AppColors.textHint),
          const SizedBox(width: 4),
          Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashedDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: List.generate(
          40,
          (i) => Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              height: 1,
              color: i.isEven ? AppColors.border : Colors.transparent,
            ),
          ),
        ),
      ),
    );
  }
}
