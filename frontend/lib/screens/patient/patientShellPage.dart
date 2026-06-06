import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/appColors.dart';
import '../../controllers/navigationController.dart';
import '../../widgets/patientBottomNav.dart';
import 'homePage.dart';
import 'appointmentsPage.dart';
import 'notificationsPage.dart';
import 'profilePage.dart';

class PatientShellPage extends StatefulWidget {
  const PatientShellPage({super.key});

  @override
  State<PatientShellPage> createState() => _PatientShellPageState();
}

class _PatientShellPageState extends State<PatientShellPage> {
  late final NavigationController _nav;

  @override
  void initState() {
    super.initState();
    _nav = Get.find<NavigationController>();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () {
        final tab = _nav.patientTabIndex.value.clamp(0, 3);
        return Scaffold(
          extendBody: true,
          backgroundColor: AppColors.background,
          body: IndexedStack(
            index: tab,
            children: const [
              PatientHomePage(),
              AppointmentsPage(),
              NotificationsPage(),
              PatientProfilePage(),
            ],
          ),
          bottomNavigationBar: PatientBottomNav(currentIndex: tab),
        );
      },
    );
  }
}
