import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_fonts.dart';
import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/appointment_status.dart';
import '../../models/enums/payment_status.dart';
import '../../state/auth_provider.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_home_provider.dart';
import '../../state/health_profile_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_confirm_dialog.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/outgoing_call_dialog.dart';
import '../patient/patient_formatters.dart';
import '../patient/widgets/appointment_status_badge.dart';
import '../patient/widgets/doctor_avatar.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
      await context.read<DoctorHomeProvider>().loadHome();
    }
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment approved.')),
      );
    }
  }

  Future<void> _decline() async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Decline visit?',
      message: 'This patient will be notified that the visit was declined.',
      confirmLabel: 'Decline',
    );
    if (confirmed != true || !mounted) {
      return;
    }

    final success = await context
        .read<AppointmentProvider>()
        .declineAppointment(widget.appointmentId);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment declined.')),
      );
    }
  }

  void _startCall() {
    final appointment =
        context.read<AppointmentProvider>().currentAppointment;
    if (appointment == null) {
      return;
    }
    if (!canJoinAvCall(appointment)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(avCallWindowEndedMessage)),
      );
      return;
    }
    final doctorName =
        context.read<AuthProvider>().currentUser?.fullName ?? 'Doctor';
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => OutgoingCallDialog(
        appointment: appointment,
        doctorName: doctorName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Patient'),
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
          final health = healthProvider.viewedPatientProfile;
          final name = patient?.fullName ?? 'Patient';
          final canApprove = appointment.status == AppointmentStatus.pending;
          final canPrescribe =
              appointment.status == AppointmentStatus.approved &&
                  appointment.prescription == null;
          final canStartCall = canJoinAvCall(appointment);
          final canMessage = canChatOnAppointment(appointment);
          final isPaid =
              appointment.payment?.status == PaymentStatus.success;
          final showFooter = canApprove ||
              canMessage ||
              canStartCall ||
              canPrescribe ||
              appointment.prescription != null;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 24.h),
                  children: [
                    if (appointmentProvider.errorMessage != null)
                      Padding(
                        padding: EdgeInsets.only(bottom: 16.h),
                        child: AppErrorBox(
                          message: appointmentProvider.errorMessage!,
                        ),
                      ),
                    _PatientHeader(
                      name: name,
                      phone: patient?.phone,
                      avatarUrl: patient?.avatarUrl,
                      patientId: patient?.id,
                      status: appointment.status,
                    ),
                    SizedBox(height: 20.h),
                    _HealthSnapshot(
                      age: health?.age?.toString() ??
                          patient?.age?.toString(),
                      bloodType: health?.bloodType,
                      allergy: _firstAllergy(health?.allergies),
                    ),
                    const _SectionLabel(label: 'VISIT'),
                    _InfoTable(
                      rows: [
                        (
                          'Date',
                          formatAppointmentBookedDay(appointment.scheduledAt),
                        ),
                        (
                          'Time',
                          formatAppointmentBookedTime(appointment.scheduledAt),
                        ),
                        ('Duration', appointment.duration),
                        ('Type', 'Video consultation'),
                        (
                          'Reason',
                          appointment.symptoms.trim().isEmpty
                              ? 'Consultation'
                              : appointment.symptoms.trim(),
                        ),
                        ('Severity', '${appointment.severity}/5'),
                        ('Payment', isPaid ? 'Paid' : 'Unpaid'),
                        if (appointment.notes != null &&
                            appointment.notes!.trim().isNotEmpty)
                          ('Notes', appointment.notes!.trim()),
                      ],
                    ),
                  ],
                ),
              ),
              if (showFooter)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(
                    20.w,
                    12.h,
                    20.w,
                    12.h + bottomInset,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      top: BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: _ActionFooter(
                    canApprove: canApprove,
                    canMessage: canMessage,
                    canStartCall: canStartCall,
                    canPrescribe: canPrescribe,
                    hasPrescription: appointment.prescription != null,
                    isLoading: appointmentProvider.isLoading,
                    onApprove: _approve,
                    onDecline: _decline,
                    onMessage: () {
                      AppRouter.goChatConversation(
                        context,
                        widget.appointmentId,
                      );
                    },
                    onStartCall: _startCall,
                    onWritePrescription: () {
                      AppRouter.goPrescriptionWrite(
                        context,
                        widget.appointmentId,
                      );
                    },
                    onViewPrescription: () {
                      AppRouter.goPrescription(
                        context,
                        widget.appointmentId,
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String? _firstAllergy(String? allergies) {
    if (allergies == null || allergies.trim().isEmpty) {
      return null;
    }
    final first = allergies.split(',').first.trim();
    return first.isEmpty ? null : first;
  }
}

class _PatientHeader extends StatelessWidget {
  const _PatientHeader({
    required this.name,
    required this.status,
    this.phone,
    this.avatarUrl,
    this.patientId,
  });

  final String name;
  final AppointmentStatus status;
  final String? phone;
  final String? avatarUrl;
  final String? patientId;

  @override
  Widget build(BuildContext context) {
    final meta = [
      if (phone != null && phone!.trim().isNotEmpty) phone!.trim(),
    ].join(' • ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DoctorAvatar(
          name: name,
          imageUrl: avatarUrl,
          size: 56.sp,
          backgroundColor: AppColors.primary,
        ),
        SizedBox(width: 14.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: AppColors.secondary,
                        fontWeight: AppFonts.light,
                      ),
                    ),
                  ),
                  AppointmentStatusBadge(status: status),
                ],
              ),
              if (meta.isNotEmpty) ...[
                SizedBox(height: 4.h),
                Text(meta, style: AppTextStyles.bodySmall),
              ],
              if (patientId != null) ...[
                SizedBox(height: 2.h),
                Text(
                  'ID ${formatPatientDisplayId(patientId!)}',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _HealthSnapshot extends StatelessWidget {
  const _HealthSnapshot({
    this.age,
    this.bloodType,
    this.allergy,
  });

  final String? age;
  final String? bloodType;
  final String? allergy;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(child: _SnapshotCell(value: age ?? '—', label: 'Age')),
            const _VRule(),
            Expanded(
              child: _SnapshotCell(
                value: bloodType?.isNotEmpty == true ? bloodType! : '—',
                label: 'Blood',
              ),
            ),
            const _VRule(),
            Expanded(
              child: _SnapshotCell(
                value: allergy?.isNotEmpty == true ? allergy! : '—',
                label: 'Allergy',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SnapshotCell extends StatelessWidget {
  const _SnapshotCell({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.body.copyWith(
            color: AppColors.secondary,
            fontWeight: AppFonts.medium,
          ),
        ),
        SizedBox(height: 4.h),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}

class _VRule extends StatelessWidget {
  const _VRule();

  @override
  Widget build(BuildContext context) {
    return VerticalDivider(width: 1.w, thickness: 1, color: AppColors.border);
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 28.h, bottom: 8.h),
      child: Text(
        label,
        style: AppTextStyles.overline.copyWith(
          color: AppColors.textMuted,
          fontWeight: AppFonts.light,
        ),
      ),
    );
  }
}

class _InfoTable extends StatelessWidget {
  const _InfoTable({required this.rows});

  final List<(String label, String value)> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110.w,
                  child: Text(rows[i].$1, style: AppTextStyles.bodySmall),
                ),
                Expanded(
                  child: Text(
                    rows[i].$2,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (i != rows.length - 1)
            Divider(height: 1.h, color: AppColors.border),
        ],
      ],
    );
  }
}

class _ActionFooter extends StatelessWidget {
  const _ActionFooter({
    required this.canApprove,
    required this.canMessage,
    required this.canStartCall,
    required this.canPrescribe,
    required this.hasPrescription,
    required this.isLoading,
    required this.onApprove,
    required this.onDecline,
    required this.onMessage,
    required this.onStartCall,
    required this.onWritePrescription,
    required this.onViewPrescription,
  });

  final bool canApprove;
  final bool canMessage;
  final bool canStartCall;
  final bool canPrescribe;
  final bool hasPrescription;
  final bool isLoading;
  final VoidCallback onApprove;
  final VoidCallback onDecline;
  final VoidCallback onMessage;
  final VoidCallback onStartCall;
  final VoidCallback onWritePrescription;
  final VoidCallback onViewPrescription;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canApprove)
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Decline',
                  variant: AppButtonVariant.outline,
                  isLoading: isLoading,
                  onPressed: isLoading ? null : onDecline,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: AppButton(
                  label: 'Approve',
                  isLoading: isLoading,
                  onPressed: isLoading ? null : onApprove,
                ),
              ),
            ],
          ),
        if (!canApprove && (canMessage || canStartCall))
          Row(
            children: [
              if (canMessage)
                Expanded(
                  child: AppButton(
                    label: 'Message',
                    icon: AppIconly.message,
                    variant: canStartCall
                        ? AppButtonVariant.outline
                        : AppButtonVariant.primary,
                    onPressed: onMessage,
                  ),
                ),
              if (canMessage && canStartCall) SizedBox(width: 10.w),
              if (canStartCall)
                Expanded(
                  child: AppButton(
                    label: 'Start',
                    icon: AppIconly.video,
                    onPressed: onStartCall,
                  ),
                ),
            ],
          ),
        if (canPrescribe) ...[
          if (canApprove || canMessage || canStartCall) SizedBox(height: 10.h),
          AppButton(
            label: 'Write prescription',
            icon: AppIconly.medicines,
            variant: (canApprove || canStartCall)
                ? AppButtonVariant.outline
                : AppButtonVariant.primary,
            onPressed: onWritePrescription,
          ),
        ],
        if (hasPrescription) ...[
          if (canApprove || canMessage || canStartCall || canPrescribe)
            SizedBox(height: 10.h),
          AppButton(
            label: 'View prescription',
            variant: AppButtonVariant.outline,
            onPressed: onViewPrescription,
          ),
        ],
      ],
    );
  }
}
