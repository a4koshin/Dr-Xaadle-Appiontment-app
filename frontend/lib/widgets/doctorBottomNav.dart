import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../app/theme/appColors.dart';
import '../controllers/appointmentController.dart';
import '../controllers/authController.dart';
import '../controllers/callInviteController.dart';
import '../controllers/navigationController.dart';
import '../data/models/appointmentModel.dart';
import 'glassBottomNavShell.dart';
import '../app/theme/appIcons.dart';

class DoctorBottomNav extends StatelessWidget {
  final int currentIndex;
  const DoctorBottomNav({super.key, required this.currentIndex});

  static const double _fabSize = 56;

  static double scrollBottomClearance(BuildContext context) {
    return GlassBottomNavShell.scrollBottomClearance(
      context,
      shellHeight: GlassBottomNavShell.fabShellHeight,
    );
  }

  void _onCallTap() {
    final ctrl = Get.find<AppointmentController>();
    final list = ctrl.appointments.where((a) => a.isApproved).toList();

    if (list.isEmpty) {
      Get.snackbar(
        'No Approved Appointments',
        'Approve a patient appointment before starting a call.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.dark,
        colorText: AppColors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 3),
        icon: const Icon(AppIcons.info, color: AppColors.white),
      );
      return;
    }

    Get.bottomSheet(
      _PatientPickerSheet(appointments: list),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }

  void _navigate(int index) {
    if (index == currentIndex) return;
    Get.find<NavigationController>().doctorTabIndex.value = index;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return GlassBottomNavShell(
      shellHeight: GlassBottomNavShell.fabShellHeight,
      overlay: Positioned(
        bottom: bottomInset +
            GlassBottomNavShell.barHeight -
            _fabSize / 2 -
            4,
        child: _CenterCallButton(onTap: _onCallTap),
      ),
      child: Row(
        children: [
          dockNavItem(
            active: currentIndex == 0,
            outIcon: AppIcons.home,
            inIcon: AppIcons.homeBold,
            label: 'Home',
            onTap: () => _navigate(0),
          ),
          dockNavItem(
            active: currentIndex == 1,
            outIcon: AppIcons.people,
            inIcon: AppIcons.peopleBold,
            label: 'Patients',
            onTap: () => _navigate(1),
          ),
          const SizedBox(width: _fabSize),
          dockNavItem(
            active: currentIndex == 3,
            outIcon: AppIcons.calendar,
            inIcon: AppIcons.calendarBold,
            label: 'Schedule',
            onTap: () => _navigate(3),
          ),
          dockNavItem(
            active: currentIndex == 4,
            outIcon: AppIcons.profile,
            inIcon: AppIcons.profileBold,
            label: 'Profile',
            onTap: () => _navigate(4),
          ),
        ],
      ),
    );
  }
}

class _CenterCallButton extends StatelessWidget {
  final VoidCallback onTap;
  const _CenterCallButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary,
              border: Border.all(
                color: AppColors.white,
                width: 3,
              ),
            ),
            child: const Icon(
              AppIcons.videoBold,
              color: AppColors.white,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

class _PatientPickerSheet extends StatelessWidget {
  final List<AppointmentModel> appointments;
  const _PatientPickerSheet({required this.appointments});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(AppIcons.videoBold,
                    color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Patient',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  Text(
                    'Choose who to call',
                    style: GoogleFonts.inter(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 8),
          ...appointments.map((appt) => _buildPatientTile(appt)),
        ],
      ),
    );
  }

  Widget _buildPatientTile(AppointmentModel appt) {
    final name = appt.patient?.fullName ?? 'Patient';
    final time = DateFormat('hh:mm a').format(appt.scheduledAt);
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'P';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Get.back();
        final auth = Get.find<AuthController>();
        final doctorName = auth.user.value?.fullName ?? 'Doctor';
        Get.find<CallInviteController>().initiateCall(
          appointmentId: appt.id,
          patientId: appt.patientId,
          doctorName: doctorName,
          patientName: appt.patient?.fullName ?? 'Patient',
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  initial,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Scheduled $time',
                    style: GoogleFonts.inter(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(AppIcons.videoBold,
                      color: AppColors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Call',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
