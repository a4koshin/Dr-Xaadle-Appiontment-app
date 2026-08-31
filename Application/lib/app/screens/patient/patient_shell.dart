import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../state/appointment_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/chat_provider.dart';
import '../../state/patient_home_provider.dart';
import '../../../router/app_router.dart';
import 'appointments_list_screen.dart';
import 'messages_screen.dart';
import 'patient_home_screen.dart';
import 'patient_profile_screen.dart';
import 'widgets/patient_bottom_nav.dart';

class PatientShell extends StatefulWidget {
  const PatientShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  late int _currentIndex;

  final _pages = const [
    PatientHomeScreen(),
    AppointmentsListScreen(),
    MessagesScreen(),
    PatientProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      if (authProvider.currentUser == null) {
        authProvider.loadCurrentUser();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: PatientBottomNav(
        currentIndex: _currentIndex,
        messagesUnreadCount: context.watch<ChatProvider>().totalUnreadCount,
        onTabSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
          if (index == 0) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) {
                return;
              }
              // Refresh banner source after booking / cancel on other tabs.
              context.read<PatientHomeProvider>().loadHome();
              context.read<AppointmentProvider>().loadMyAppointments();
            });
          }
          if (index == 2) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) {
                return;
              }
              context.read<ChatProvider>().loadConversations();
              context.read<AppointmentProvider>().loadMyAppointments();
            });
          }
        },
        onFabPressed: () {
          AppRouter.goChooseVisitType(context);
        },
      ),
    );
  }
}
