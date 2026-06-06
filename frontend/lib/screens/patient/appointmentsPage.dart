import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../controllers/appointmentController.dart';
import '../../controllers/callInviteController.dart';
import '../../data/models/appointmentModel.dart';
import '../../app/theme/appColors.dart';
import '../../app/routes/appRoutes.dart';
import '../../widgets/appToast.dart';
import '../../widgets/glassBottomNavShell.dart';
import '../../app/theme/appIcons.dart';

class AppointmentsPage extends StatefulWidget {
  const AppointmentsPage({super.key});

  @override
  State<AppointmentsPage> createState() => _AppointmentsPageState();
}

class _AppointmentsPageState extends State<AppointmentsPage>
    with SingleTickerProviderStateMixin {
  final AppointmentController _apptCtrl = Get.find<AppointmentController>();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _apptCtrl.fetchMyAppointments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: Obx(() {
        if (_apptCtrl.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final all = _apptCtrl.appointments;
        final upcoming = all.where((a) => a.isApproved && a.isUpcoming).toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
        final pending = all.where((a) => a.isPending).toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
        final completed = all.where((a) => a.isCompleted).toList()
          ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

        return TabBarView(
          controller: _tabController,
          children: [
            _buildList(upcoming, 'upcoming'),
            _buildList(pending, 'pending'),
            _buildList(completed, 'completed'),
          ],
        );
      }),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(104),
      child: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: false,
        title: Text(
          'My Appointments',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        actions: const [],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Obx(() {
            final all = _apptCtrl.appointments;
            final upcomingCount =
                all.where((a) => a.isApproved && a.isUpcoming).length;
            final pendingCount = all.where((a) => a.isPending).length;
            final completedCount = all.where((a) => a.isCompleted).length;

            return Container(
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.primary,
                indicatorWeight: 2.5,
                labelStyle: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                tabs: [
                  _buildTab('Upcoming', upcomingCount),
                  _buildTab('Pending', pendingCount),
                  _buildTab('Completed', completedCount),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  Tab _buildTab(String label, int count) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildList(List<AppointmentModel> appointments, String type) {
    if (appointments.isEmpty) {
      return _buildEmptyState(type);
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _apptCtrl.fetchMyAppointments,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          16,
          20,
          16,
          GlassBottomNavShell.scrollBottomClearance(context),
        ),
        itemCount: appointments.length,
        itemBuilder: (context, index) {
          return _buildCard(appointments[index], type);
        },
      ),
    );
  }

  Widget _buildEmptyState(String type) {
    final config = _emptyStateConfig(type);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: (config['color'] as Color).withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                config['icon'] as IconData,
                size: 36,
                color: (config['color'] as Color).withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              config['title'] as String,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              config['subtitle'] as String,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            if (type != 'completed') ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Get.toNamed(AppRoutes.doctorProfile),
                icon: const Icon(AppIcons.add, size: 18),
                label: Text(
                  'Book Appointment',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Map<String, dynamic> _emptyStateConfig(String type) {
    switch (type) {
      case 'upcoming':
        return {
          'icon': AppIcons.eventAvailable,
          'color': AppColors.primary,
          'title': 'No upcoming appointments',
          'subtitle': 'Book a consultation and your\nconfirmed appointments show here.',
        };
      case 'pending':
        return {
          'icon': AppIcons.hourglass,
          'color': AppColors.warning,
          'title': 'No pending requests',
          'subtitle': 'When you book an appointment,\nit will appear here while awaiting approval.',
        };
      default:
        return {
          'icon': AppIcons.history,
          'color': AppColors.textHint,
          'title': 'No completed appointments',
          'subtitle': 'Your consultation history\nwill appear here.',
        };
    }
  }

  Widget _buildCard(AppointmentModel appt, String type) {
    final accentColor = _accentColor(appt.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.dark.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left accent bar
              Container(width: 4, color: accentColor),

              // Card body
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCardHeader(appt, accentColor),
                      const SizedBox(height: 14),
                      _buildCardMeta(appt),
                      if (appt.isApproved && appt.isUpcoming) ...[
                        const SizedBox(height: 12),
                        _buildCountdownBadge(appt),
                      ],
                      const SizedBox(height: 14),
                      _buildDivider(),
                      const SizedBox(height: 14),
                      _buildActions(appt),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardHeader(AppointmentModel appt, Color accentColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date block
        Container(
          width: 52,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: accentColor.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                DateFormat('d').format(appt.scheduledAt),
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                DateFormat('MMM').format(appt.scheduledAt).toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Day + time
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat('EEEE').format(appt.scheduledAt),
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    AppIcons.clock,
                    size: 13,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    DateFormat('hh:mm a').format(appt.scheduledAt),
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    AppIcons.timer,
                    size: 13,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${appt.slotDuration} min',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Status chip
        _buildStatusChip(appt.status),
      ],
    );
  }

  Widget _buildCardMeta(AppointmentModel appt) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          _buildMetaRow(
            AppIcons.health,
            'Symptoms',
            appt.symptoms,
            maxLines: 2,
          ),
          const SizedBox(height: 8),
          _buildMetaRow(
            AppIcons.warning,
            'Severity',
            '${appt.severity}/10',
          ),
          if (appt.notes != null && appt.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildMetaRow(
              AppIcons.note,
              'Notes',
              appt.notes!,
              maxLines: 2,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetaRow(
    IconData icon,
    String label,
    String value, {
    int maxLines = 1,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppColors.textHint),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: GoogleFonts.inter(
            fontSize: 12,
            color: AppColors.textHint,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildCountdownBadge(AppointmentModel appt) {
    final countdown = appt.scheduledAt.difference(DateTime.now());
    String countdownText;
    if (countdown.inDays > 0) {
      countdownText =
          'In ${countdown.inDays}d ${countdown.inHours % 24}h';
    } else if (countdown.inHours > 0) {
      countdownText =
          'In ${countdown.inHours}h ${countdown.inMinutes % 60}m';
    } else {
      countdownText = 'In ${countdown.inMinutes}m';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            AppIcons.schedule,
            size: 13,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Text(
            countdownText,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(color: AppColors.border, height: 1);
  }

  Widget _buildActions(AppointmentModel appt) {
    return Column(
      children: [
        // Join Call — upcoming approved
        if (appt.isApproved && appt.isUpcoming)
          _actionButton(
            label: 'Join Video Call',
            icon: AppIcons.videoCall,
            backgroundColor: AppColors.dark,
            foregroundColor: AppColors.white,
            onTap: () =>
                Get.find<CallInviteController>().showPatientCannotStartCallSnackbar(),
          ),

        // View Prescription — completed with prescription
        if (appt.isCompleted && appt.prescription != null) ...[
          if (appt.isApproved && appt.isUpcoming) const SizedBox(height: 8),
          _actionButton(
            label: 'View Prescription',
            icon: AppIcons.medication,
            outlined: true,
            outlineColor: AppColors.primary,
            foregroundColor: AppColors.primary,
            onTap: () =>
                Get.toNamed(AppRoutes.prescription, arguments: appt.id),
          ),
        ],

        // Rate consultation — completed, no review
        if (appt.isCompleted && !appt.hasReview) ...[
          if (appt.prescription != null) const SizedBox(height: 8),
          _actionButton(
            label: 'Rate Consultation',
            icon: AppIcons.starBold,
            backgroundColor: const Color(0xFFFFC107),
            foregroundColor: AppColors.dark,
            onTap: () => Get.toNamed(AppRoutes.review, arguments: appt.id),
          ),
        ],

        // Cancel — pending or approved
        if (appt.isPending || appt.isApproved) ...[
          if (appt.isApproved && appt.isUpcoming) const SizedBox(height: 8),
          Obx(() => _actionButton(
                label: 'Cancel Appointment',
                icon: AppIcons.cancelOutline,
                outlined: true,
                outlineColor: AppColors.error,
                foregroundColor: AppColors.error,
                loading: _apptCtrl.isSubmitting.value,
                onTap: () => _confirmCancel(appt.id),
              )),
        ],
      ],
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    Color? backgroundColor,
    Color? foregroundColor,
    bool outlined = false,
    Color? outlineColor,
    bool loading = false,
  }) {
    if (outlined) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: loading ? null : onTap,
          icon: Icon(icon, size: 17),
          label: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: foregroundColor,
            padding: const EdgeInsets.symmetric(vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            side: BorderSide(color: outlineColor ?? AppColors.border),
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: loading ? null : onTap,
        icon: loading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                ),
              )
            : Icon(icon, size: 17),
        label: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          padding: const EdgeInsets.symmetric(vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  void _confirmCancel(String appointmentId) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.warning,
                color: AppColors.error,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Cancel Appointment',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
          ],
        ),
        content: Text(
          'This action cannot be undone. Are you sure you want to cancel this appointment?',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Get.back(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Text(
                    'Keep it',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    Get.back();
                    await _apptCtrl.cancelAppointment(appointmentId);
                    if (_apptCtrl.errorMessage.value.isEmpty) {
                      AppToast.showSuccess('Appointment cancelled');
                    } else {
                      AppToast.showError(_apptCtrl.errorMessage.value);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _accentColor(String status) {
    switch (status) {
      case 'APPROVED':
        return AppColors.primary;
      case 'PENDING':
        return AppColors.warning;
      case 'COMPLETED':
        return AppColors.dark;
      case 'DECLINED':
        return AppColors.error;
      default:
        return AppColors.textHint;
    }
  }

  Widget _buildStatusChip(String status) {
    Color color;
    String label;
    IconData icon;

    switch (status) {
      case 'APPROVED':
        color = AppColors.primary;
        label = 'Approved';
        icon = AppIcons.successOutline;
        break;
      case 'PENDING':
        color = AppColors.warning;
        label = 'Pending';
        icon = AppIcons.hourglass;
        break;
      case 'COMPLETED':
        color = AppColors.dark;
        label = 'Completed';
        icon = AppIcons.task;
        break;
      case 'DECLINED':
        color = AppColors.error;
        label = 'Declined';
        icon = AppIcons.cancelOutline;
        break;
      default:
        color = AppColors.textHint;
        label = status;
        icon = AppIcons.info;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
