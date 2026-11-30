import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_fonts.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_responsive.dart';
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
import 'widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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

class _AppointmentStatusScreenState extends State<AppointmentStatusScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAppointment();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _loadAppointment();
    }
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
        appointment.status == AppointmentStatus.declined ||
        appointment.status == AppointmentStatus.expired) {
      return false;
    }

    if (appointment.status == AppointmentStatus.pendingPayment) {
      return true;
    }

    final payment = appointment.payment;
    if (payment == null) {
      return appointment.status == AppointmentStatus.pending;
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
    return appointment.status == AppointmentStatus.pendingPayment ||
        appointment.status == AppointmentStatus.pending ||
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

  String _statusMessage({
    required AppointmentModel appointment,
    required bool needsPayment,
  }) {
    if (appointment.status == AppointmentStatus.expired) {
      return 'This reservation expired before payment. Please book a new slot.';
    }
    if (needsPayment ||
        appointment.status == AppointmentStatus.pendingPayment) {
      return 'Complete payment within 10 minutes to hold this slot and notify your doctor.';
    }
    if (appointment.status == AppointmentStatus.pending) {
      return 'Payment received. Your doctor will review this visit shortly.';
    }
    if (appointment.status == AppointmentStatus.approved) {
      return 'You are confirmed. Join the call when it is time.';
    }
    if (appointment.status == AppointmentStatus.completed) {
      return 'This visit is complete.';
    }
    if (appointment.status == AppointmentStatus.declined) {
      return 'This visit was declined. Book a new time when you are ready.';
    }
    return 'This visit was cancelled.';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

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
              padding: EdgeInsets.all(20.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppErrorBox(message: message),
                  SizedBox(height: 16.h),
                  AppButton(
                    label: 'Try again',
                    onPressed: appointmentProvider.isLoading
                        ? null
                        : _loadAppointment,
                  ),
                  SizedBox(height: 12.h),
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
        final doctor = doctorProvider.doctorUser?.doctorProfile;
        final specialization = doctor?.specialization ?? 'General Practice';
        final rating = doctor?.rating ?? 0;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text('Book with $doctorName'),
          ),
          body: AppResponsive.constrainContent(
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BookingFlowHeader(
                        doctorName: doctorName,
                        subtitle: needsPayment
                            ? 'Review and pay'
                            : 'Your visit',
                        activeStep: needsPayment ? 4 : 5,
                        showNavigation: false,
                      ),
                      SizedBox(height: 18.h),
                      Text(
                        needsPayment ? 'Review and pay' : 'Your visit',
                        style: AppTextStyles.heading4.copyWith(
                          color: AppColors.secondary,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        _statusMessage(
                          appointment: appointment,
                          needsPayment: needsPayment,
                        ),
                        style: AppTextStyles.bodySmall,
                      ),
                      if (appointmentProvider.errorMessage != null) ...[
                        SizedBox(height: 14.h),
                        AppErrorBox(
                          message: appointmentProvider.errorMessage!,
                        ),
                      ],
                      SizedBox(height: 16.h),
                      _DoctorCard(
                        doctorName: doctorName,
                        specialization: specialization,
                        rating: rating,
                        avatarUrl: doctorAvatarUrl(doctorProvider),
                        status: needsPayment ? null : appointment.status,
                      ),
                      SizedBox(height: 12.h),
                      _VisitDetailsCard(
                        scheduledAt: appointment.scheduledAt,
                        reason: _reasonLabel(appointment),
                        notes: appointment.notes,
                      ),
                      if (needsPayment) ...[
                        SizedBox(height: 12.h),
                        _PaymentCard(
                          consultationFee: fee,
                          serviceFee: 0,
                        ),
                        SizedBox(height: 12.h),
                        const _CancellationNote(),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  20.w,
                  10.h,
                  20.w,
                  12.h + bottomInset,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(color: AppColors.border),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (needsPayment)
                      AppButton(
                        label: 'Pay ${formatMoneyFixed(fee)} with EVC Plus',
                        icon: AppIconly.wallet,
                        onPressed: () {
                          AppRouter.goPaymentInitiate(
                            context,
                            appointment.id,
                          );
                        },
                      ),
                    if (canJoin)
                      AppButton(
                        label: 'Join call',
                        icon: AppIconly.videoBold,
                        onPressed: () {
                          AppRouter.goCall(context, appointment.id);
                        },
                      ),
                    if (canManage) ...[
                      if (needsPayment || canJoin) SizedBox(height: 10.h),
                      AppButton(
                        label: 'Reschedule',
                        variant: AppButtonVariant.outline,
                        onPressed: () {
                          AppRouter.goAppointmentReschedule(
                            context,
                            appointment.id,
                          );
                        },
                      ),
                      SizedBox(height: 4.h),
                      _CancelAppointmentButton(
                        appointmentId: appointment.id,
                      ),
                    ],
                    if (appointment.status == AppointmentStatus.completed &&
                        appointment.reviewId == null) ...[
                      if (canJoin) SizedBox(height: 10.h),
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
                        SizedBox(height: 10.h),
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
          ),
        );
      },
    );
  }
}

class _DoctorCard extends StatelessWidget {
  const _DoctorCard({
    required this.doctorName,
    required this.specialization,
    required this.rating,
    this.avatarUrl,
    this.status,
  });

  final String doctorName;
  final String specialization;
  final double rating;
  final String? avatarUrl;
  final AppointmentStatus? status;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => AppRouter.goDoctorProfile(context),
        borderRadius: BorderRadius.circular(16.r),
        child: Ink(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Row(
            children: [
              DoctorAvatar(
                name: doctorName,
                imageUrl: avatarUrl,
                size: 52.sp,
                backgroundColor: AppColors.primary,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctorName,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.secondary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      specialization,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Row(
                      children: [
                        Icon(
                          AppIconly.starBold,
                          size: 12.sp,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          rating.toStringAsFixed(1),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.secondary,
                            fontWeight: AppFonts.medium,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Icon(
                          AppIconly.video,
                          size: 12.sp,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          'Video',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (status != null)
                AppointmentStatusBadge(status: status!)
              else
                Icon(
                  AppIconly.chevronRight,
                  size: 18.sp,
                  color: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VisitDetailsCard extends StatelessWidget {
  const _VisitDetailsCard({
    required this.scheduledAt,
    required this.reason,
    this.notes,
  });

  final DateTime scheduledAt;
  final String reason;
  final String? notes;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 12.h),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _ScheduleCell(
                      icon: AppIconly.calendar,
                      label: 'Date',
                      value: formatReviewDate(scheduledAt),
                    ),
                  ),
                  VerticalDivider(
                    width: 24.w,
                    thickness: 1,
                    color: AppColors.border,
                  ),
                  Expanded(
                    child: _ScheduleCell(
                      icon: AppIconly.time,
                      label: 'Time',
                      value: formatHeroTime(scheduledAt),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1.h, color: AppColors.border),
          _DetailRow(
            icon: AppIconly.video,
            label: 'Visit type',
            value: 'Video consultation',
          ),
          Divider(height: 1.h, indent: 50.w, color: AppColors.border),
          _DetailRow(
            icon: AppIconly.heart,
            label: 'Reason',
            value: reason,
          ),
          if (notes != null && notes!.trim().isNotEmpty) ...[
            Divider(height: 1.h, indent: 50.w, color: AppColors.border),
            _DetailRow(
              icon: AppIconly.message,
              label: 'Notes',
              value: notes!.trim(),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleCell extends StatelessWidget {
  const _ScheduleCell({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32.w,
          height: 32.h,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, size: 16.sp, color: AppColors.primary),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.caption),
              SizedBox(height: 2.h),
              Text(
                value,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32.w,
            height: 32.h,
            decoration: BoxDecoration(
              color: AppColors.fieldFill,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(icon, size: 16.sp, color: AppColors.secondary),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                SizedBox(height: 2.h),
                Text(
                  value,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.secondary,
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
      padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 10.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 32.w,
                height: 32.h,
                decoration: BoxDecoration(
                  color: AppColors.actionPaymentLight,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  AppIconly.wallet,
                  size: 16.sp,
                  color: AppColors.actionPayment,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  'Payment summary',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
              ),
              Text(
                'EVC Plus',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: AppFonts.medium,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          _FeeRow(
            label: 'Consultation fee',
            value: formatMoneyFixed(consultationFee),
          ),
          SizedBox(height: 8.h),
          _FeeRow(
            label: 'Service fee',
            value: formatMoneyFixed(serviceFee),
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10.h),
            child: Divider(height: 1.h, color: AppColors.border),
          ),
          Row(
            children: [
              Text(
                'Total due',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.secondary,
                ),
              ),
              const Spacer(),
              Text(
                formatMoneyFixed(total),
                style: AppTextStyles.heading3.copyWith(
                  color: AppColors.primary,
                  fontSize: 20.sp,
                ),
              ),
            ],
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
    return Row(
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
    );
  }
}

class _CancellationNote extends StatelessWidget {
  const _CancellationNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            AppIconly.shield,
            size: 16.sp,
            color: AppColors.primary,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              'Free cancellation up to 2 hours before your appointment.',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.secondary,
                height: 1.4,
              ),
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
    return TextButton(
      onPressed: () => CancelAppointmentDialog.run(context, appointmentId),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.error,
        minimumSize: const Size(0, 40),
      ),
      child: Text(
        'Cancel appointment',
        style: AppTextStyles.label.copyWith(
          color: AppColors.error,
        ),
      ),
    );
  }
}
