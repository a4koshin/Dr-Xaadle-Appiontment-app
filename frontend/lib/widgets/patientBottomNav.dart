import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/theme/appColors.dart';
import '../controllers/notificationController.dart';
import '../controllers/navigationController.dart';
import 'glassBottomNavShell.dart';
import '../app/theme/appIcons.dart';

class PatientBottomNav extends StatelessWidget {
  final int currentIndex;
  const PatientBottomNav({super.key, required this.currentIndex});

  static double scrollBottomClearance(BuildContext context) {
    return GlassBottomNavShell.scrollBottomClearance(context);
  }

  void _navigate(int index) {
    if (index == currentIndex) return;
    Get.find<NavigationController>().patientTabIndex.value = index;
    if (index == 2) {
      final notifications = Get.find<NotificationController>();
      notifications.fetchNotifications().then((_) => notifications.markAllRead());
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassBottomNavShell(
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
            outIcon: AppIcons.calendar,
            inIcon: AppIcons.calendarBold,
            label: 'Book',
            onTap: () => _navigate(1),
          ),
          dockNavItem(
            active: currentIndex == 2,
            outIcon: AppIcons.notification,
            inIcon: AppIcons.notificationBold,
            label: 'Alerts',
            onTap: () => _navigate(2),
            icon: currentIndex == 2
                ? null
                : Obx(() {
                    final count =
                        Get.find<NotificationController>().unreadCount.value;
                    final color =
                        AppColors.dark.withValues(alpha: 0.55);
                    return Badge(
                      isLabelVisible: count > 0,
                      label: Text('$count', style: const TextStyle(fontSize: 9)),
                      backgroundColor: AppColors.error,
                      child: Icon(
                        AppIcons.notification,
                        size: 22,
                        color: color,
                      ),
                    );
                  }),
          ),
          dockNavItem(
            active: currentIndex == 3,
            outIcon: AppIcons.profile,
            inIcon: AppIcons.profileBold,
            label: 'Profile',
            onTap: () => _navigate(3),
          ),
        ],
      ),
    );
  }
}
