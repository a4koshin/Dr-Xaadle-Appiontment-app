import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../app/theme/appColors.dart';
import '../app/routes/appRoutes.dart';
import '../controllers/notificationController.dart';
import '../controllers/homeController.dart';
import '../controllers/navigationController.dart';

class PatientBottomNav extends StatelessWidget {
  final int currentIndex;
  const PatientBottomNav({super.key, required this.currentIndex});

  void _onCallTap() {
    final home = Get.find<HomeController>();
    final appt = home.upcomingAppointment.value;
    if (appt == null || !appt.isApproved) {
      Get.snackbar(
        'No Approved Appointment',
        'You can start a video call only after your appointment is approved.',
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
    Get.toNamed(AppRoutes.patientCall, arguments: appt.id);
  }

  void _navigate(int index) {
    if (index == currentIndex) return;
    Get.find<NavigationController>().patientTabIndex.value = index;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.dark.withOpacity(0.07),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _buildItem(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
              _buildItem(1, Icons.calendar_today_outlined, Icons.calendar_today_rounded, 'Book'),
              _buildCallButton(),
              _buildNotifItem(),
              _buildItem(4, Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItem(int index, IconData outIcon, IconData inIcon, String label) {
    final active = currentIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _navigate(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: active ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                active ? inIcon : outIcon,
                color: active ? AppColors.primary : AppColors.textHint,
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color: active ? AppColors.primary : AppColors.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCallButton() {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onCallTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.38),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.videocam_rounded,
                color: AppColors.white,
                size: 25,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Call',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotifItem() {
    final active = currentIndex == 3;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _navigate(3),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: active ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Obx(() {
                final count =
                    Get.find<NotificationController>().unreadCount.value;
                return Badge(
                  isLabelVisible: count > 0,
                  label: Text(
                    '$count',
                    style: const TextStyle(fontSize: 9),
                  ),
                  backgroundColor: AppColors.error,
                  child: Icon(
                    active
                        ? Icons.notifications_rounded
                        : Icons.notifications_outlined,
                    color: active ? AppColors.primary : AppColors.textHint,
                    size: 22,
                  ),
                );
              }),
            ),
            const SizedBox(height: 2),
            Text(
              'Alerts',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color: active ? AppColors.primary : AppColors.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
