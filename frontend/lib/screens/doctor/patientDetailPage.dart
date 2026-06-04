import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../controllers/appointmentController.dart';
import '../../data/models/appointmentModel.dart';
import '../../data/models/prescriptionModel.dart';
import '../../data/repositories/appointmentRepository.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';

class PatientDetailPage extends StatefulWidget {
  const PatientDetailPage({super.key});

  @override
  State<PatientDetailPage> createState() => _PatientDetailPageState();
}

class _PatientDetailPageState extends State<PatientDetailPage> {
  final AppointmentController _appointmentController =
      Get.find<AppointmentController>();
  final AppointmentRepository _appointmentRepository = AppointmentRepository();
  final String? appointmentId = Get.arguments as String?;

  final _historyLoading = false.obs;
  final _patientHistory = <AppointmentModel>[].obs;

  @override
  void initState() {
    super.initState();
    if (appointmentId != null) {
      _appointmentController.fetchAppointmentById(appointmentId!).then((_) {
        final patientId =
            _appointmentController.selectedAppointment.value?.patientId;
        if (patientId != null) {
          _loadPatientHistory(patientId);
        }
      });
    }
  }

  Future<void> _loadPatientHistory(String patientId) async {
    _historyLoading.value = true;
    try {
      final res = await _appointmentRepository.getPatientHistory(patientId);
      final list = res['data'] as List<dynamic>;
      _patientHistory.value = list
          .map((e) => AppointmentModel.fromJson(e as Map<String, dynamic>))
          .where((a) => a.prescription != null)
          .toList();
    } catch (_) {
      _patientHistory.clear();
    } finally {
      _historyLoading.value = false;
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
          'Patient Detail',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ),
      body: Obx(() {
        final appointment = _appointmentController.selectedAppointment.value;
        final isLoading = _appointmentController.isDetailLoading.value;
        final isStale = appointment?.id != appointmentId;

        if (isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (isStale) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: AppColors.textHint,
                ),
                const SizedBox(height: 12),
                Text(
                  'Failed to load appointment.',
                  style: GoogleFonts.inter(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    if (appointmentId != null) {
                      _appointmentController.fetchAppointmentById(appointmentId!);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        if (appointment == null) {
          return Center(
            child: Text(
              'Appointment not found.',
              style: GoogleFonts.inter(color: AppColors.textSecondary),
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Patient info card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.dark,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          appointment.patient?.fullName.isNotEmpty == true
                              ? appointment.patient!.fullName[0].toUpperCase()
                              : 'P',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appointment.patient?.fullName ?? 'Patient',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            appointment.patient?.phone ?? '',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppColors.white.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusChip(appointment.status),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Appointment info
              _buildSectionTitle('Appointment Info'),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _buildInfoRow(
                      Icons.calendar_today_outlined,
                      'Date',
                      DateFormat('EEEE, MMM d, yyyy').format(appointment.scheduledAt),
                    ),
                    const Divider(color: AppColors.border, height: 24),
                    _buildInfoRow(
                      Icons.access_time_rounded,
                      'Time',
                      DateFormat('hh:mm a').format(appointment.scheduledAt),
                    ),
                    const Divider(color: AppColors.border, height: 24),
                    _buildInfoRow(
                      Icons.timer_outlined,
                      'Duration',
                      '${appointment.slotDuration} minutes',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Triage info
              _buildSectionTitle('Triage Information'),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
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
                      'Symptoms',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.textHint,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      appointment.symptoms,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppColors.dark,
                        height: 1.5,
                      ),
                    ),

                    const Divider(color: AppColors.border, height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Severity',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.textHint,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getSeverityColor(appointment.severity).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${appointment.severity}/10',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _getSeverityColor(appointment.severity),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Divider(color: AppColors.border, height: 24),

                    _buildInfoRow(
                      Icons.timer_outlined,
                      'Duration of symptoms',
                      appointment.duration,
                    ),

                    if (appointment.notes != null) ...[
                      const Divider(color: AppColors.border, height: 24),
                      Text(
                        'Additional Notes',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppColors.textHint,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        appointment.notes!,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppColors.dark,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Medical history
              _buildSectionTitle('Medical History'),
              const SizedBox(height: 10),
              Obx(() {
                if (_historyLoading.value) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 2,
                      ),
                    ),
                  );
                }

                if (_patientHistory.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      'No past prescriptions on record.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                }

                return Column(
                  children: _patientHistory.map((past) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildHistoryPrescriptionCard(
                        past.prescription!,
                        past.scheduledAt,
                      ),
                    );
                  }).toList(),
                );
              }),

              const SizedBox(height: 20),

              // Payment info
              if (appointment.payment != null) ...[
                _buildSectionTitle('Payment'),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(
                        Icons.payment_rounded,
                        'Method',
                        appointment.payment!.method == 'EVC_PLUS'
                            ? 'Hormuud EVC+'
                            : 'Somtel E-Dahab',
                      ),
                      const Divider(color: AppColors.border, height: 24),
                      _buildInfoRow(
                        Icons.attach_money_rounded,
                        'Amount',
                        '\$${appointment.payment!.amount.toStringAsFixed(2)}',
                      ),
                      const Divider(color: AppColors.border, height: 24),
                      _buildInfoRow(
                        Icons.check_circle_outline_rounded,
                        'Status',
                        appointment.payment!.status,
                        valueColor: appointment.payment!.isSuccess
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Prescription
              if (appointment.prescription != null) ...[
                _buildSectionTitle('Prescription'),
                const SizedBox(height: 10),
                _buildPrescriptionCard(appointment.prescription!),
                const SizedBox(height: 20),
              ],

              // Action buttons
              if (appointment.isPending) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          _appointmentController.declineAppointment(appointment.id);
                          Get.back();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: const BorderSide(color: AppColors.error),
                        ),
                        child: Text(
                          'Decline',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          _appointmentController.approveAppointment(appointment.id);
                          Get.back();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Approve',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              // Join call button
              if (appointment.isApproved) ...[
                ElevatedButton.icon(
                  onPressed: () => Get.toNamed(
                    AppRoutes.doctorCall,
                    arguments: appointment.id,
                  ),
                  icon: const Icon(Icons.video_call_rounded, size: 22),
                  label: Text(
                    'Join Call',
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
              ],

              // Write / View prescription button
              if (appointment.isApproved || appointment.isCompleted) ...[
                OutlinedButton.icon(
                  onPressed: () => Get.toNamed(
                    AppRoutes.writePrescription,
                    arguments: appointment.id,
                  ),
                  icon: const Icon(Icons.edit_note_rounded, size: 22),
                  label: Text(
                    appointment.prescription != null
                        ? 'Edit Prescription'
                        : 'Write Prescription',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dark,
                    minimumSize: const Size(double.infinity, 54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: const BorderSide(color: AppColors.border),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              const SizedBox(height: 20),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildHistoryPrescriptionCard(
    PrescriptionModel prescription,
    DateTime appointmentDate,
  ) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.history_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prescription.diagnosis,
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                      Text(
                        DateFormat('EEEE, MMM d, yyyy').format(appointmentDate),
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (prescription.medications.isNotEmpty) ...[
            const Divider(color: AppColors.border, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Medications',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textHint,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...prescription.medications.map(
                    (med) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '• ${med.name} — ${med.dosage}, ${med.frequency}',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.dark,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrescriptionCard(PrescriptionModel prescription) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.06),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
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
                        prescription.diagnosis,
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                      Text(
                        DateFormat('MMM d, yyyy').format(prescription.createdAt),
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Instructions
          if (prescription.instructions != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Instructions',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textHint,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    prescription.instructions!,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.dark,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Medications
          if (prescription.medications.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text(
                'Medications',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textHint,
                ),
              ),
            ),
            ...prescription.medications.asMap().entries.map((entry) {
              final i = entry.key;
              final med = entry.value;
              final isLast = i == prescription.medications.length - 1;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          margin: const EdgeInsets.only(top: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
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
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  _buildMedChip(Icons.medication_outlined, med.dosage),
                                  _buildMedChip(Icons.schedule_outlined, med.frequency),
                                  _buildMedChip(Icons.hourglass_bottom_outlined, med.duration),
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
                    const Divider(
                      color: AppColors.border,
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                    ),
                ],
              );
            }),
          ],

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildMedChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.textHint),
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

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppColors.textHint,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? AppColors.dark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    String label;
    switch (status) {
      case 'APPROVED':
        color = AppColors.success;
        label = 'Approved';
        break;
      case 'PENDING':
        color = AppColors.warning;
        label = 'Pending';
        break;
      case 'COMPLETED':
        color = AppColors.primary;
        label = 'Completed';
        break;
      case 'DECLINED':
        color = AppColors.error;
        label = 'Declined';
        break;
      default:
        color = AppColors.textHint;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Color _getSeverityColor(int severity) {
    if (severity <= 3) return AppColors.success;
    if (severity <= 6) return AppColors.warning;
    return AppColors.error;
  }
}
