import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/appColors.dart';
import '../../controllers/navigationController.dart';
import '../../widgets/doctorBottomNav.dart';
import 'homePage.dart';
import 'patientsPage.dart';
import 'schedulePage.dart';
import 'profilePage.dart';

class DoctorShellPage extends StatefulWidget {
  const DoctorShellPage({super.key});

  @override
  State<DoctorShellPage> createState() => _DoctorShellPageState();
}

class _DoctorShellPageState extends State<DoctorShellPage> {
  late final NavigationController _nav;

  @override
  void initState() {
    super.initState();
    _nav = Get.find<NavigationController>();
  }

  int _toStackIndex(int navIndex) {
    switch (navIndex) {
      case 1:
        return 1;
      case 3:
        return 2;
      case 4:
        return 3;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () {
        final tab = _nav.doctorTabIndex.value;
        return Scaffold(
          extendBody: true,
          backgroundColor: AppColors.background,
          body: IndexedStack(
            index: _toStackIndex(tab),
            children: const [
              DoctorHomePage(),
              DoctorPatientsPage(),
              SchedulePage(),
              DoctorProfileEditPage(),
            ],
          ),
          bottomNavigationBar: DoctorBottomNav(currentIndex: tab),
        );
      },
    );
  }
}
