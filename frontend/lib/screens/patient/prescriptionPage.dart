import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import '../../app/theme/appIcons.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../controllers/prescriptionController.dart';
import '../../controllers/renewalController.dart';
import '../../data/models/prescriptionModel.dart';
import '../../app/theme/appColors.dart';

class PrescriptionPage extends StatefulWidget {
  const PrescriptionPage({super.key});

  @override
  State<PrescriptionPage> createState() => _PrescriptionPageState();
}

class _PrescriptionPageState extends State<PrescriptionPage> {
  final PrescriptionController _prescriptionController =
      Get.find<PrescriptionController>();
  final RenewalController _renewalController = Get.find<RenewalController>();
  final String? appointmentId = Get.arguments as String?;

  @override
  void initState() {
    super.initState();
    if (appointmentId != null) {
      _prescriptionController.fetchPrescription(appointmentId!);
    }
  }

  Future<void> _requestRenewal(PrescriptionModel prescription) async {
    final noteController = TextEditingController();
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text(
          'Request Renewal',
          style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: noteController,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Optional note for your doctor',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(onPressed: () => Get.back(result: true), child: const Text('Request')),
        ],
      ),
    );
    if (confirmed == true) {
      final note = noteController.text.trim();
      await _renewalController.requestRenewal(
        prescriptionId: prescription.id,
        patientNote: note.isEmpty ? null : note,
      );
    }
    noteController.dispose();
  }

  Future<void> _downloadPdf(PrescriptionModel prescription) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(20),
                decoration: pw.BoxDecoration(
                  color: PdfColors.teal,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Dr. Xaadle',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      'Medical Prescription',
                      style: const pw.TextStyle(
                        fontSize: 14,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 24),

              // Date
              pw.Text(
                'Date: ${DateFormat('MMMM d, yyyy').format(prescription.createdAt)}',
                style: const pw.TextStyle(
                  fontSize: 12,
                  color: PdfColors.grey700,
                ),
              ),

              pw.SizedBox(height: 20),

              // Diagnosis
              pw.Text(
                'Diagnosis',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey900,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                prescription.diagnosis,
                style: const pw.TextStyle(
                  fontSize: 12,
                  color: PdfColors.blueGrey700,
                ),
              ),

              if (prescription.instructions != null) ...[
                pw.SizedBox(height: 16),
                pw.Text(
                  'Instructions',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blueGrey900,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  prescription.instructions!,
                  style: const pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.blueGrey700,
                  ),
                ),
              ],

              pw.SizedBox(height: 20),

              // Medications
              pw.Text(
                'Medications',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey900,
                ),
              ),
              pw.SizedBox(height: 10),

              ...prescription.medications.map(
                (med) => pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 10),
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        med.name,
                        style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blueGrey900,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Dosage: ${med.dosage}',
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                      pw.Text(
                        'Frequency: ${med.frequency}',
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                      pw.Text(
                        'Duration: ${med.duration}',
                        style: const pw.TextStyle(fontSize: 11),
                      ),
                      if (med.notes != null)
                        pw.Text(
                          'Notes: ${med.notes}',
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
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
          'Prescription',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        actions: [
          Obx(() {
            final prescription = _prescriptionController.prescription.value;
            if (prescription == null) return const SizedBox.shrink();
            return IconButton(
              onPressed: () => _downloadPdf(prescription),
              icon: const Icon(
                AppIcons.download,
                color: AppColors.primary,
              ),
            );
          }),
        ],
      ),
      body: Obx(() {
        if (_prescriptionController.isDetailLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final prescription = _prescriptionController.prescription.value;

        if (prescription == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(AppIcons.error,
                    size: 48, color: AppColors.textHint),
                const SizedBox(height: 12),
                Text(
                  'Could not load prescription.',
                  style: GoogleFonts.inter(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    if (appointmentId != null) {
                      _prescriptionController.fetchPrescription(appointmentId!);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.dark,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            AppIcons.medical,
                            color: AppColors.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dr. Xaadle',
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.white,
                              ),
                            ),
                            Text(
                              DateFormat(
                                'MMMM d, yyyy',
                              ).format(prescription.createdAt),
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppColors.white.withOpacity(0.6),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Diagnosis
              _buildSectionTitle('Diagnosis'),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  prescription.diagnosis,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.dark,
                    height: 1.6,
                  ),
                ),
              ),

              // Instructions
              if (prescription.instructions != null) ...[
                const SizedBox(height: 20),
                _buildSectionTitle('Instructions'),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primary.withOpacity(0.2),
                    ),
                  ),
                  child: Text(
                    prescription.instructions!,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppColors.dark,
                      height: 1.6,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Medications
              _buildSectionTitle(
                'Medications (${prescription.medications.length})',
              ),
              const SizedBox(height: 10),

              ...prescription.medications.map(
                (med) => _buildMedicationCard(med),
              ),

              const SizedBox(height: 28),

              // Download button
              ElevatedButton.icon(
                onPressed: () => _downloadPdf(prescription),
                icon: const Icon(AppIcons.download, size: 20),
                label: Text(
                  'Download PDF',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Obx(() => OutlinedButton.icon(
                onPressed: _renewalController.isSubmitting.value
                    ? null
                    : () => _requestRenewal(prescription),
                icon: const Icon(AppIcons.refresh, size: 20),
                label: Text(
                  'Request Renewal',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  side: const BorderSide(color: AppColors.primary),
                ),
              )),

              const SizedBox(height: 32),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.spaceGrotesk(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.dark,
      ),
    );
  }

  Widget _buildMedicationCard(MedicationModel medication) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  AppIcons.medication,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                medication.name,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 12),
          _buildMedRow(AppIcons.dosage, 'Dosage', medication.dosage),
          const SizedBox(height: 8),
          _buildMedRow(AppIcons.frequency, 'Frequency', medication.frequency),
          const SizedBox(height: 8),
          _buildMedRow(AppIcons.timer, 'Duration', medication.duration),
          if (medication.notes != null) ...[
            const SizedBox(height: 8),
            _buildMedRow(AppIcons.note, 'Notes', medication.notes!),
          ],
        ],
      ),
    );
  }

  Widget _buildMedRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textHint),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.dark,
            ),
          ),
        ),
      ],
    );
  }
}
