import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../app/theme/appColors.dart';
import '../app/routes/appRoutes.dart';
import '../controllers/appointmentController.dart';
import '../controllers/navigationController.dart';
import '../data/models/appointmentModel.dart';
import 'glassBottomNavShell.dart';

class DoctorBottomNav extends StatelessWidget {
  final int currentIndex;
  const DoctorBottomNav({super.key, required this.currentIndex});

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
        icon: const Icon(Icons.info_outline_rounded, color: AppColors.white),
      );
      return;
    }

    // Always show picker so doctor can choose which patient to call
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
    return GlassBottomNavShell(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          glassNavTab(
            active: currentIndex == 0,
            outIcon: Icons.home_outlined,
            inIcon: Icons.home_rounded,
            label: 'Home',
            onTap: () => _navigate(0),
          ),
          glassNavTab(
            active: currentIndex == 1,
            outIcon: Icons.people_outline_rounded,
            inIcon: Icons.people_rounded,
            label: 'Patients',
            onTap: () => _navigate(1),
          ),
          glassNavCallTab(onTap: _onCallTap),
          glassNavTab(
            active: currentIndex == 3,
            outIcon: Icons.calendar_today_outlined,
            inIcon: Icons.calendar_today_rounded,
            label: 'Schedule',
            onTap: () => _navigate(3),
          ),
          glassNavTab(
            active: currentIndex == 4,
            outIcon: Icons.person_outline_rounded,
            inIcon: Icons.person_rounded,
            label: 'Profile',
            onTap: () => _navigate(4),
          ),
        ],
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
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 18),

          // Title
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.videocam_rounded,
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
        Get.toNamed(AppRoutes.doctorCall, arguments: appt.id);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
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
                  const Icon(Icons.videocam_rounded,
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
