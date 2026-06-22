import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/appointment_status.dart';
import '../../models/enums/payment_status.dart';
import '../../state/appointment_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import '../patient/patient_formatters.dart';
import '../patient/widgets/appointment_status_badge.dart';

class AppointmentStatusScreen extends StatefulWidget {
  const AppointmentStatusScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<AppointmentStatusScreen> createState() =>
      _AppointmentStatusScreenState();
}

class _AppointmentStatusScreenState extends State<AppointmentStatusScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppointmentProvider>().loadAppointmentById(
            widget.appointmentId,
          );
    });
  }

  bool _needsPayment(AppointmentProvider provider) {
    final appointment = provider.currentAppointment;
    if (appointment == null) {
      return false;
    }

    if (appointment.status == AppointmentStatus.cancelled ||
        appointment.status == AppointmentStatus.declined) {
      return false;
    }

    final payment = appointment.payment;
    if (payment == null) {
      return true;
    }

    return payment.status != PaymentStatus.success;
  }

  bool _canJoinCall(AppointmentProvider provider) {
    final appointment = provider.currentAppointment;
    if (appointment == null) {
      return false;
    }

    if (appointment.status != AppointmentStatus.approved) {
      return false;
    }

    final payment = appointment.payment;
    if (payment == null || payment.status != PaymentStatus.success) {
      return false;
    }

    final now = DateTime.now();
    final diff = appointment.scheduledAt.difference(now).inMinutes;
    return diff <= 15 && diff >= -60;
  }

  void _joinCall() {
    AppRouter.goCall(context, widget.appointmentId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Appointment'),
      ),
      body: Consumer<AppointmentProvider>(
        builder: (context, appointmentProvider, child) {
          if (appointmentProvider.isLoading &&
              appointmentProvider.currentAppointment == null) {
            return const AppLoadingSpinner(message: 'Loading appointment...');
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
              _InfoRow(
                label: 'Symptoms',
                value: appointment.symptoms,
              ),
              const SizedBox(height: 12),
              _InfoRow(
                label: 'Severity',
                value: '${appointment.severity}/5',
              ),
              const SizedBox(height: 12),
              _InfoRow(
                label: 'Duration',
                value: appointment.duration,
              ),
              if (appointment.notes != null && appointment.notes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                _InfoRow(
                  label: 'Notes',
                  value: appointment.notes!,
                ),
              ],
              const SizedBox(height: 28),
              if (_needsPayment(appointmentProvider))
                AppButton(
                  label: 'Pay now',
                  onPressed: () {
                    AppRouter.goPaymentInitiate(context, appointment.id);
                  },
                ),
              if (_canJoinCall(appointmentProvider)) ...[
                AppButton(
                  label: 'Join call',
                  icon: Icons.videocam_rounded,
                  onPressed: _joinCall,
                ),
              ],
              if (appointment.status == AppointmentStatus.completed &&
                  appointment.reviewId == null) ...[
                const SizedBox(height: 12),
                AppButton(
                  label: 'Write a review',
                  variant: AppButtonVariant.outline,
                  onPressed: () {
                    AppRouter.goReview(context, appointment.id);
                  },
                ),
              ],
              if (appointment.prescription != null) ...[
                const SizedBox(height: 12),
                AppButton(
                  label: 'View prescription',
                  variant: AppButtonVariant.outline,
                  onPressed: () {
                    AppRouter.goPrescription(context, appointment.id);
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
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
