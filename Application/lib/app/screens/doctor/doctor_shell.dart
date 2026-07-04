import 'package:flutter/material.dart';

import '../../design/app_colors.dart';
import '../patient/messages_screen.dart';
import 'doctor_home_screen.dart';
import 'doctor_profile_screen.dart';
import 'patients_list_screen.dart';
import 'widgets/doctor_bottom_nav.dart';

class DoctorShell extends StatefulWidget {
  const DoctorShell({
    super.key,
    this.initialIndex = 0,
  });

  final int initialIndex;

  @override
  State<DoctorShell> createState() => _DoctorShellState();
}

class _DoctorShellState extends State<DoctorShell> {
  late int _currentIndex;

  final _pages = const [
    DoctorHomeScreen(),
    PatientsListScreen(),
    MessagesScreen(),
    DoctorProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: DoctorBottomNav(
        currentIndex: _currentIndex,
        onTabSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }
}
