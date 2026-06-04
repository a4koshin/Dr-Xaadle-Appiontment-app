import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/theme/appColors.dart';
import '../app/routes/appRoutes.dart';
import '../controllers/notificationController.dart';
import '../controllers/homeController.dart';
import '../controllers/navigationController.dart';
import 'glassBottomNavShell.dart';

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
            outIcon: Icons.calendar_today_outlined,
            inIcon: Icons.calendar_today_rounded,
            label: 'Book',
            onTap: () => _navigate(1),
          ),
          glassNavCallTab(onTap: _onCallTap),
          glassNavTab(
            active: currentIndex == 3,
            outIcon: Icons.notifications_outlined,
            inIcon: Icons.notifications_rounded,
            label: 'Alerts',
            onTap: () => _navigate(3),
            icon: Obx(() {
              final count =
                  Get.find<NotificationController>().unreadCount.value;
              return Badge(
                isLabelVisible: count > 0,
                label: Text('$count', style: const TextStyle(fontSize: 9)),
                backgroundColor: AppColors.error,
                child: Icon(
                  currentIndex == 3
                      ? Icons.notifications_rounded
                      : Icons.notifications_outlined,
                  color: currentIndex == 3
                      ? AppColors.primary
                      : AppColors.textHint,
                  size: 22,
                ),
              );
            }),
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
