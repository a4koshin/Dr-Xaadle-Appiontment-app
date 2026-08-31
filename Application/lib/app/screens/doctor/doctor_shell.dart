import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../state/appointment_provider.dart';
import '../../state/chat_provider.dart';
import '../../state/doctor_home_provider.dart';
import '../patient/messages_screen.dart';
import 'doctor_home_screen.dart';
import 'doctor_profile_screen.dart';
import 'patients_list_screen.dart';
import 'widgets/doctor_bottom_nav.dart';

/// Lets nested dashboard widgets switch the doctor bottom tabs without remounting.
class DoctorShellTabs extends InheritedWidget {
  const DoctorShellTabs({
    super.key,
    required this.selectTab,
    required super.child,
  });

  final ValueChanged<int> selectTab;

  static DoctorShellTabs? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<DoctorShellTabs>();
  }

  static void goTo(BuildContext context, int index) {
    maybeOf(context)?.selectTab(index);
  }

  @override
  bool updateShouldNotify(DoctorShellTabs oldWidget) {
    return selectTab != oldWidget.selectTab;
  }
}

class DoctorShell extends StatefulWidget {
  const DoctorShell({super.key, this.initialIndex = 0});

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

  void _selectTab(int index) {
    setState(() {
      _currentIndex = index;
    });
    // Refresh home data when returning to Today so banner reflects
    // approve / cancel / complete done on other screens.
    if (index == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        context.read<DoctorHomeProvider>().loadHome();
        context.read<AppointmentProvider>().loadPendingAppointments();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DoctorShellTabs(
      selectTab: _selectTab,
      child: Scaffold(
        backgroundColor: AppColors.background,
        extendBody: true,
        body: IndexedStack(index: _currentIndex, children: _pages),
        bottomNavigationBar: DoctorBottomNav(
          currentIndex: _currentIndex,
          onTabSelected: _selectTab,
          messagesUnreadCount: context.watch<ChatProvider>().totalUnreadCount,
        ),
      ),
    );
  }
}
