import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/theme/appColors.dart';
import '../app/routes/appRoutes.dart';

class DoctorBottomNav extends StatelessWidget {
  final int currentIndex;

  const DoctorBottomNav({
    super.key,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) {
          if (index == currentIndex) return;
          switch (index) {
            case 0:
              Get.offAllNamed(AppRoutes.doctorHome);
              break;
            case 1:
              Get.offAllNamed(AppRoutes.doctorPatients);
              break;
            case 2:
              Get.offAllNamed(AppRoutes.doctorSchedule);
              break;
            case 3:
              Get.offAllNamed(AppRoutes.doctorProfile2);
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline_rounded),
            activeIcon: Icon(Icons.people_rounded),
            label: 'Patients',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            activeIcon: Icon(Icons.calendar_today_rounded),
            label: 'Schedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}