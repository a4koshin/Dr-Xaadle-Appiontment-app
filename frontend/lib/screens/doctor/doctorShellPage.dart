import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/navigationController.dart';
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
    _nav.doctorTabIndex.value = 0;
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
      () => IndexedStack(
        index: _toStackIndex(_nav.doctorTabIndex.value),
        children: const [
          DoctorHomePage(),
          DoctorPatientsPage(),
          SchedulePage(),
          DoctorProfileEditPage(),
        ],
      ),
    );
  }
}
