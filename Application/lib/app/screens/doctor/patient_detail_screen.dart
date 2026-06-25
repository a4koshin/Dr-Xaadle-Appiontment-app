import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/appointment_status.dart';
import '../../state/auth_provider.dart';
import '../../state/appointment_provider.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppointmentProvider>().loadAppointmentById(
            widget.appointmentId,
          );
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
      body: Consumer<AppointmentProvider>(
        builder: (context, appointmentProvider, child) {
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
                AppButton(
                  label: 'Message patient',
                  icon: Icons.chat_bubble_outline_rounded,
                  variant: AppButtonVariant.outline,
                  onPressed: () {
                    AppRouter.goChatConversation(context, widget.appointmentId);
                  },
                ),
                const SizedBox(height: 12),
              ],
              if (canStartCall) ...[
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
                const SizedBox(height: 12),
              ],
              if (canPrescribe)
                AppButton(
                  label: 'Write prescription',
                  icon: Icons.medication_outlined,
                  onPressed: () {
                    AppRouter.goPrescriptionWrite(context, widget.appointmentId);
                  },
                ),
              if (appointment.prescription != null)
                AppButton(
                  label: 'View prescription receipt',
                  variant: AppButtonVariant.outline,
                  onPressed: () {
                    AppRouter.goPrescription(context, widget.appointmentId);
                  },
                ),
            ],
          );
        },
      ),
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
