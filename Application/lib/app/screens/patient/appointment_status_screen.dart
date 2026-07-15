import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../models/enums/appointment_status.dart';
import '../../models/enums/payment_status.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'patient_formatters.dart';
import 'widgets/appointment_status_badge.dart';
import 'widgets/booking_flow_header.dart';
import 'widgets/cancel_appointment_dialog.dart';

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
      _loadAppointment();
    });
  }

  Future<void> _loadAppointment() async {
    await context.read<AppointmentProvider>().loadAppointmentById(
          widget.appointmentId,
        );
    if (!mounted) {
      return;
    }
    await context.read<DoctorProvider>().loadProfile();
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

    final diff = appointment.scheduledAt.difference(DateTime.now()).inMinutes;
    return diff <= 15 && diff >= -60;
  }

  bool _canManage(AppointmentProvider provider) {
    final appointment = provider.currentAppointment;
    if (appointment == null) {
      return false;
    }
    return appointment.status == AppointmentStatus.pending ||
        appointment.status == AppointmentStatus.approved;
  }

  String _doctorName(DoctorProvider doctorProvider) {
    final name = doctorProvider.doctorUser?.fullName.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    return 'Dr. Xaadle';
  }

  double _consultationFee(
    AppointmentModel appointment,
    DoctorProvider doctorProvider,
  ) {
    final payment = appointment.payment;
    if (payment != null) {
      return payment.amount;
    }

    return doctorProvider.doctorUser?.doctorProfile?.consultationFee ?? 0;
  }

  String _reasonLabel(AppointmentModel appointment) {
    final symptoms = appointment.symptoms.trim();
    if (symptoms.isEmpty) {
      return 'General consultation';
    }
    return symptoms;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<AppointmentProvider, DoctorProvider>(
      builder: (context, appointmentProvider, doctorProvider, child) {
        final doctorName = _doctorName(doctorProvider);

        if (appointmentProvider.isLoading &&
            appointmentProvider.currentAppointment == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(title: Text('Book with $doctorName')),
            body: const AppLoadingSpinner(message: 'Loading appointment...'),
          );
        }

        final appointment = appointmentProvider.currentAppointment;
        if (appointment == null) {
          final message = appointmentProvider.errorMessage ??
              'Appointment not found.';
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(title: Text('Book with $doctorName')),
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppErrorBox(message: message),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Try again',
                    onPressed: appointmentProvider.isLoading
                        ? null
                        : _loadAppointment,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Go back',
                    variant: AppButtonVariant.outline,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          );
        }

        final fee = _consultationFee(appointment, doctorProvider);
        final needsPayment = _needsPayment(appointmentProvider);
        final canJoin = _canJoinCall(appointmentProvider);
        final canManage = _canManage(appointmentProvider);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text('Book with $doctorName'),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BookingFlowHeader(
                              doctorName: doctorName,
                              subtitle: '',
                              activeStep: needsPayment ? 4 : 5,
                              showNavigation: false,
                            ),
                            if (!needsPayment) ...[
                              const SizedBox(height: 16),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: AppointmentStatusBadge(
                                  status: appointment.status,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            if (appointmentProvider.errorMessage != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: AppErrorBox(
                                  message: appointmentProvider.errorMessage!,
                                ),
                              ),
                          ],
                        ),
                      ),
                      _ReviewDetailsSection(
                          children: [
                            _ReviewRow(
                              label: 'Doctor',
                              value: doctorName,
                            ),
                            const _ReviewDivider(),
                            _ReviewRow(
                              label: 'Visit type',
                              value: 'Video consultation',
                            ),
                            const _ReviewDivider(),
                            _ReviewRow(
                              label: 'Reason',
                              value: _reasonLabel(appointment),
                            ),
                            const _ReviewDivider(),
                            _ReviewRow(
                              label: 'Date',
                              value: formatReviewDate(appointment.scheduledAt),
                            ),
                            const _ReviewDivider(),
                            _ReviewRow(
                              label: 'Time',
                              value: formatHeroTime(appointment.scheduledAt),
                            ),
                          ],
                        ),
                      if (needsPayment) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                          child: _PaymentCard(
                            consultationFee: fee,
                            serviceFee: 0,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                AppIconly.shield,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Free cancellation up to 2 hours before your appointment.',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textMuted,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (!needsPayment &&
                          appointment.notes != null &&
                          appointment.notes!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _ReviewDetailsSection(
                          children: [
                            _ReviewRow(
                              label: 'Notes',
                              value: appointment.notes!,
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (needsPayment)
                        AppButton(
                          label:
                              'Pay ${formatMoneyFixed(fee)} with EVC Plus →',
                          onPressed: () {
                            AppRouter.goPaymentInitiate(
                              context,
                              appointment.id,
                            );
                          },
                        ),
                      if (canJoin)
                        AppButton(
                          label: 'Join call →',
                          icon: AppIconly.videoBold,
                          onPressed: () {
                            AppRouter.goCall(context, appointment.id);
                          },
                        ),
                      if (canManage) ...[
                        if (needsPayment || canJoin) const SizedBox(height: 12),
                        AppButton(
                          label: 'Reschedule',
                          onPressed: () {
                            AppRouter.goAppointmentReschedule(
                              context,
                              appointment.id,
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        _CancelAppointmentButton(appointmentId: appointment.id),
                      ],
                      if (appointment.status == AppointmentStatus.completed &&
                          appointment.reviewId == null) ...[
                        if (canJoin) const SizedBox(height: 12),
                        AppButton(
                          label: 'Write a review',
                          variant: AppButtonVariant.outline,
                          onPressed: () {
                            AppRouter.goReview(context, appointment.id);
                          },
                        ),
                      ],
                      if (appointment.prescription != null) ...[
                        if (canJoin ||
                            canManage ||
                            (appointment.status ==
                                    AppointmentStatus.completed &&
                                appointment.reviewId == null))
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
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ReviewDetailsSection extends StatelessWidget {
  const _ReviewDetailsSection({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _ReviewDivider extends StatelessWidget {
  const _ReviewDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, color: AppColors.border);
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.label.copyWith(
              color: AppColors.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({
    required this.consultationFee,
    required this.serviceFee,
  });

  final double consultationFee;
  final double serviceFee;

  @override
  Widget build(BuildContext context) {
    final total = consultationFee + serviceFee;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _FeeRow(
            label: 'Consultation fee',
            value: formatMoneyFixed(consultationFee),
          ),
          const Divider(height: 1, color: AppColors.border),
          _FeeRow(
            label: 'Service fee',
            value: formatMoneyFixed(serviceFee),
          ),
          const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Text(
                  'Total',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
                const Spacer(),
                Text(
                  formatMoneyFixed(total),
                  style: AppTextStyles.heading3.copyWith(
                    color: AppColors.primary,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: AppTextStyles.label.copyWith(
              color: AppColors.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CancelAppointmentButton extends StatelessWidget {
  const _CancelAppointmentButton({required this.appointmentId});

  final String appointmentId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => CancelAppointmentDialog.run(context, appointmentId),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, 48),
          backgroundColor: AppColors.error,
          foregroundColor: AppColors.textOnPrimary,
          elevation: 0,
        ),
        child: Text(
          'Cancel appointment',
          style: AppTextStyles.button,
        ),
      ),
    );
  }
}
