import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../controllers/appointmentController.dart';
import '../../controllers/callInviteController.dart';
import '../../data/models/appointmentModel.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';
import '../../app/theme/appIcons.dart';

class AppointmentStatusPage extends StatefulWidget {
  const AppointmentStatusPage({super.key});

  @override
  State<AppointmentStatusPage> createState() => _AppointmentStatusPageState();
}

class _AppointmentStatusPageState extends State<AppointmentStatusPage> {
  final AppointmentController _controller = Get.find<AppointmentController>();
  late final String appointmentId;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    appointmentId = Get.arguments as String? ?? '';
    if (appointmentId.isNotEmpty) {
      _controller.fetchAppointmentById(appointmentId);
      _startPolling();
    }
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      final appt = _controller.selectedAppointment.value;
      if (appt != null && appt.status == 'PENDING') {
        _controller.fetchAppointmentById(appointmentId);
      } else {
        _pollTimer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Get.offAllNamed(AppRoutes.patientHome),
          child: const Icon(
            AppIcons.back,
            color: AppColors.dark,
            size: 20,
          ),
        ),
        title: Text(
          'Appointment Status',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ),
      body: Obx(() {
        final appt = _controller.selectedAppointment.value;

        if (appt == null) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _controller.fetchAppointmentById(appointmentId),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 12),
                _buildStatusCard(appt),
                const SizedBox(height: 20),
                _buildDetailsCard(appt),
                const SizedBox(height: 28),
                if (appt.isApproved) _buildJoinCallButton(appt),
                if (appt.isApproved) const SizedBox(height: 12),
                _buildHomeButton(),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Get.offAllNamed(AppRoutes.appointments),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dark,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Text(
                    'View All Appointments',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildStatusCard(AppointmentModel appt) {
    final config = _statusConfig(appt);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      decoration: BoxDecoration(
        color: config.bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: config.borderColor),
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: config.iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(config.icon, color: config.iconColor, size: 40),
          ),
          const SizedBox(height: 20),
          Text(
            config.title,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            config.subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          if (appt.isPending) ...[
            const SizedBox(height: 20),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailsCard(AppointmentModel appt) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Appointment Details',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 16),
          _buildDetailRow(
            AppIcons.calendar,
            'Date',
            DateFormat('EEEE, MMMM d, yyyy').format(appt.scheduledAt),
          ),
          _buildDetailDivider(),
          _buildDetailRow(
            AppIcons.clock,
            'Time',
            DateFormat('hh:mm a').format(appt.scheduledAt),
          ),
          _buildDetailDivider(),
          _buildDetailRow(
            AppIcons.medical,
            'Symptoms',
            appt.symptoms,
          ),
          _buildDetailDivider(),
          _buildDetailRow(
            AppIcons.info,
            'Status',
            _statusLabel(appt.status),
            valueColor: _statusColor(appt.status),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textHint),
          const SizedBox(width: 10),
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
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? AppColors.dark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailDivider() =>
      const Divider(color: AppColors.border, height: 1);

  Widget _buildJoinCallButton(AppointmentModel appt) {
    return GestureDetector(
      onTap: () =>
          Get.find<CallInviteController>().showPatientCannotStartCallSnackbar(),
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(AppIcons.videoBold, color: AppColors.white, size: 22),
            const SizedBox(width: 10),
            Text(
              'Join Video Call',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeButton() {
    return OutlinedButton(
      onPressed: () => Get.offAllNamed(AppRoutes.patientHome),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: const BorderSide(color: AppColors.primary),
      ),
      child: Text(
        'Back to Home',
        style: GoogleFonts.spaceGrotesk(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  _StatusConfig _statusConfig(AppointmentModel appt) {
    switch (appt.status) {
      case 'APPROVED':
        return _StatusConfig(
          icon: AppIcons.success,
          iconColor: AppColors.success,
          iconBg: AppColors.success.withOpacity(0.12),
          bgColor: AppColors.success.withOpacity(0.04),
          borderColor: AppColors.success.withOpacity(0.2),
          title: 'Appointment Approved!',
          subtitle:
              'Dr. Xaadle has approved your appointment.\nYou can now join the video call.',
        );
      case 'DECLINED':
        return _StatusConfig(
          icon: AppIcons.cancel,
          iconColor: AppColors.error,
          iconBg: AppColors.error.withOpacity(0.12),
          bgColor: AppColors.error.withOpacity(0.04),
          borderColor: AppColors.error.withOpacity(0.2),
          title: 'Appointment Declined',
          subtitle: _declinedSubtitle(appt),
        );
      case 'CANCELLED':
        return _StatusConfig(
          icon: AppIcons.removeCircle,
          iconColor: AppColors.textHint,
          iconBg: AppColors.textHint.withOpacity(0.12),
          bgColor: AppColors.background,
          borderColor: AppColors.border,
          title: 'Appointment Cancelled',
          subtitle: 'This appointment has been cancelled.',
        );
      default:
        return _StatusConfig(
          icon: AppIcons.hourglass,
          iconColor: AppColors.primary,
          iconBg: AppColors.primary.withOpacity(0.12),
          bgColor: AppColors.primary.withOpacity(0.04),
          borderColor: AppColors.primary.withOpacity(0.2),
          title: 'Awaiting Approval',
          subtitle:
              'Your appointment request has been submitted.\nThe doctor will review and approve it shortly.',
        );
    }
  }

  String _declinedSubtitle(AppointmentModel appt) {
    final payment = appt.payment;
    if (payment != null && (payment.isSuccess || payment.status == 'REFUNDED')) {
      final amount = payment.amount.toStringAsFixed(2);
      if (payment.status == 'REFUNDED') {
        return 'Your appointment was declined.\nYour payment of \$$amount has been refunded.';
      }
      return 'Your appointment was declined.\nWe will refund your payment of \$$amount.';
    }
    return 'Your appointment was declined.\nPlease book a new appointment when you are ready.';
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'PENDING':
        return 'Pending Approval';
      case 'APPROVED':
        return 'Approved';
      case 'DECLINED':
        return 'Declined';
      case 'CANCELLED':
        return 'Cancelled';
      case 'COMPLETED':
        return 'Completed';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'APPROVED':
        return AppColors.success;
      case 'DECLINED':
      case 'CANCELLED':
        return AppColors.error;
      default:
        return AppColors.primary;
    }
  }
}

class _StatusConfig {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color bgColor;
  final Color borderColor;
  final String title;
  final String subtitle;

  const _StatusConfig({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.bgColor,
    required this.borderColor,
    required this.title,
    required this.subtitle,
  });
}
