import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/appointment_status.dart';
import '../../state/auth_provider.dart';
import '../../state/appointment_provider.dart';
import '../../state/health_profile_provider.dart';
import '../../widgets/outgoing_call_dialog.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../patient/patient_formatters.dart';
import '../patient/widgets/appointment_status_badge.dart';
import '../../../router/app_router.dart';

class PatientDetailScreen extends StatefulWidget {
  const PatientDetailScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<AppointmentProvider>();
      await provider.loadAppointmentById(widget.appointmentId);
      if (!mounted) {
        return;
      }
      final patientId = provider.currentAppointment?.patient?.id;
      if (patientId != null) {
        await context.read<HealthProfileProvider>().loadPatientProfile(
              patientId,
            );
      }
    });
  }

  Future<void> _approve() async {
    final provider = context.read<AppointmentProvider>();
    final success = await provider.approveAppointment(widget.appointmentId);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment approved.')),
      );
    }
  }

  Future<void> _decline() async {
    final provider = context.read<AppointmentProvider>();
    final success = await provider.declineAppointment(widget.appointmentId);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment declined.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Patient detail'),
      ),
      body: Consumer2<AppointmentProvider, HealthProfileProvider>(
        builder: (context, appointmentProvider, healthProvider, child) {
          if (appointmentProvider.isLoading &&
              appointmentProvider.currentAppointment == null) {
            return const AppLoadingSpinner(message: 'Loading patient...');
          }

          final appointment = appointmentProvider.currentAppointment;
          if (appointment == null) {
            return Center(
              child: Text(
                appointmentProvider.errorMessage ?? 'Appointment not found.',
                style: AppTextStyles.bodySmall,
              ),
            );
          }

          final patient = appointment.patient;
          final canApprove = appointment.status == AppointmentStatus.pending;
          final canPrescribe = appointment.status == AppointmentStatus.approved &&
              appointment.prescription == null;
          final canStartCall = canJoinVideoCall(appointment);
          final canMessage = canChatOnAppointment(appointment);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (appointmentProvider.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: AppErrorBox(
                    message: appointmentProvider.errorMessage!,
                  ),
                ),
              if (patient != null) ...[
                Text(patient.fullName, style: AppTextStyles.heading3),
                if (patient.phone != null) ...[
                  const SizedBox(height: 4),
                  Text(patient.phone!, style: AppTextStyles.bodySmall),
                ],
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  AppointmentStatusBadge(status: appointment.status),
                  const Spacer(),
                  Text(
                    formatAppointmentDateTime(appointment.scheduledAt),
                    style: AppTextStyles.label,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _DetailRow(label: 'Symptoms', value: appointment.symptoms),
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Severity',
                value: '${appointment.severity}/5',
              ),
              const SizedBox(height: 12),
              _DetailRow(label: 'Duration', value: appointment.duration),
              if (appointment.notes != null &&
                  appointment.notes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                _DetailRow(label: 'Notes', value: appointment.notes!),
              ],
              const SizedBox(height: 28),
              Text('Health profile', style: AppTextStyles.heading4),
              const SizedBox(height: 12),
              if (healthProvider.isLoadingPatientProfile)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (healthProvider.viewedPatientProfile == null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.fieldFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'No health profile on file for this patient.',
                    style: AppTextStyles.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                )
              else ...[
                _HealthProfileGrid(
                  items: [
                    (
                      'Age',
                      healthProvider.viewedPatientProfile!.age?.toString() ??
                          '—',
                    ),
                    (
                      'Gender',
                      healthProvider.viewedPatientProfile!.gender ?? '—',
                    ),
                    (
                      'Blood type',
                      healthProvider.viewedPatientProfile!.bloodType ?? '—',
                    ),
                    (
                      'Weight',
                      healthProvider.viewedPatientProfile!.weight ?? '—',
                    ),
                    (
                      'Height',
                      healthProvider.viewedPatientProfile!.height ?? '—',
                    ),
                    if (healthProvider.viewedPatientProfile!.allergies != null &&
                        healthProvider
                            .viewedPatientProfile!.allergies!.isNotEmpty)
                      (
                        'Allergies',
                        healthProvider.viewedPatientProfile!.allergies!,
                      ),
                    if (healthProvider
                                .viewedPatientProfile!.chronicConditions !=
                            null &&
                        healthProvider.viewedPatientProfile!.chronicConditions!
                            .isNotEmpty)
                      (
                        'Chronic conditions',
                        healthProvider
                            .viewedPatientProfile!.chronicConditions!,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 28),
              if (canApprove) ...[
                AppButton(
                  label: 'Approve',
                  isLoading: appointmentProvider.isLoading,
                  onPressed:
                      appointmentProvider.isLoading ? null : _approve,
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Decline',
                  variant: AppButtonVariant.outline,
                  isLoading: appointmentProvider.isLoading,
                  onPressed:
                      appointmentProvider.isLoading ? null : _decline,
                ),
              ],
              if (canMessage) ...[
                if (canApprove) const SizedBox(height: 12),
                AppButton(
                  label: 'Message patient',
                  icon: Icons.chat_bubble_outline_rounded,
                  variant: AppButtonVariant.outline,
                  onPressed: () {
                    AppRouter.goChatConversation(context, widget.appointmentId);
                  },
                ),
              ],
              if (canStartCall) ...[
                if (canApprove || canMessage) const SizedBox(height: 12),
                AppButton(
                  label: 'Start video call',
                  icon: Icons.videocam_rounded,
                  onPressed: () {
                    final doctorName =
                        context.read<AuthProvider>().currentUser?.fullName ??
                            'Doctor';
                    showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => OutgoingCallDialog(
                        appointment: appointment,
                        doctorName: doctorName,
                      ),
                    );
                  },
                ),
              ],
              if (canPrescribe) ...[
                if (canApprove || canMessage || canStartCall)
                  const SizedBox(height: 12),
                AppButton(
                  label: 'Write prescription',
                  icon: Icons.medication_outlined,
                  onPressed: () {
                    AppRouter.goPrescriptionWrite(context, widget.appointmentId);
                  },
                ),
              ],
              if (appointment.prescription != null) ...[
                if (canApprove || canMessage || canStartCall || canPrescribe)
                  const SizedBox(height: 12),
                AppButton(
                  label: 'View prescription receipt',
                  variant: AppButtonVariant.outline,
                  onPressed: () {
                    AppRouter.goPrescription(context, widget.appointmentId);
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _HealthProfileGrid extends StatelessWidget {
  const _HealthProfileGrid({required this.items});

  final List<(String label, String value)> items;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      if (i > 0) {
        rows.add(const SizedBox(height: 12));
      }
      final left = items[i];
      final hasRight = i + 1 < items.length;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _DetailRow(label: left.$1, value: left.$2),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: hasRight
                  ? _DetailRow(label: items[i + 1].$1, value: items[i + 1].$2)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 4),
        Text(value, style: AppTextStyles.body),
      ],
    );
  }
}
