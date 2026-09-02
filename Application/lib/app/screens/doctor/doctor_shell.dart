import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../state/appointment_provider.dart';
import '../../state/chat_provider.dart';
import '../../state/doctor_home_provider.dart';
import '../../state/doctor_provider.dart';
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

  static void goTo(BuildContext context, int index) {
    final shellState = context.findAncestorStateOfType<_DoctorShellState>();
    shellState?._selectTab(index);
  }

  @override
  bool updateShouldNotify(DoctorShellTabs oldWidget) => false;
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _refreshTab(_currentIndex);
    });
  }

  void _selectTab(int index) {
    if (_currentIndex == index) {
      _refreshTab(index);
      return;
    }
    setState(() {
      _currentIndex = index;
    });
    _refreshTab(index);
  }

  void _refreshTab(int index) {
    if (index == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        context.read<DoctorHomeProvider>().loadHome();
        context.read<AppointmentProvider>().loadPendingAppointments();
      });
    } else if (index == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        context.read<DoctorProvider>().loadPatients();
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
