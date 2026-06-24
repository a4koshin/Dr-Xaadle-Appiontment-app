import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/appointment_status.dart';
import '../../models/enums/payment_status.dart';
import '../../state/appointment_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/patient_home_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'patient_formatters.dart';
import 'widgets/patient_hero_card.dart';
import 'widgets/patient_home_header.dart';
import 'widgets/patient_quick_actions_row.dart';
import 'widgets/patient_recent_prescriptions_table.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.currentUser == null) {
      await authProvider.loadCurrentUser();
    }

    if (!mounted) {
      return;
    }

    final homeProvider = context.read<PatientHomeProvider>();
    final doctorProvider = context.read<DoctorProvider>();
    final appointmentProvider = context.read<AppointmentProvider>();

    await homeProvider.loadHome();
    await doctorProvider.loadProfile();
    await appointmentProvider.loadMyAppointments();
  }

  void _joinConsultation(
    PatientHomeProvider homeProvider,
    AppointmentProvider appointmentProvider,
  ) {
    final upcoming = homeProvider.upcomingAppointment;
    if (upcoming == null) {
      return;
    }

    if (upcoming.status == AppointmentStatus.approved) {
      final payment = upcoming.payment;
      if (payment != null && payment.status == PaymentStatus.success) {
        AppRouter.goCall(context, upcoming.id);
        return;
      }
    }

    AppRouter.goAppointment(context, upcoming.id);
  }

  String _doctorName(DoctorProvider doctorProvider) {
    final user = doctorProvider.doctorUser;
    if (user != null && user.fullName.trim().isNotEmpty) {
      return user.fullName.trim();
    }
    return 'Dr. Xaadle';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: Consumer4<PatientHomeProvider, DoctorProvider, AuthProvider,
              AppointmentProvider>(
            builder: (
              context,
              homeProvider,
              doctorProvider,
              authProvider,
              appointmentProvider,
              child,
            ) {
              if (homeProvider.isLoading && doctorProvider.doctorUser == null) {
                return const AppLoadingSpinner(message: 'Loading home...');
              }

              final upcoming = homeProvider.upcomingAppointment;
              final lastPrescription = homeProvider.lastPrescription;
              final fullName =
                  authProvider.currentUser?.fullName ?? 'Patient';
              final doctorName = _doctorName(doctorProvider);

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                children: [
                  PatientHomeHeader(
                    fullName: fullName,
                    hasUnreadNotifications:
                        homeProvider.unreadNotificationCount > 0,
                    onNotificationTap: () {
                      AppRouter.goNotifications(context);
                    },
                  ),
                  if (homeProvider.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    AppErrorBox(message: homeProvider.errorMessage!),
                  ],
                  const SizedBox(height: 20),
                  PatientHeroCard(
                    upcomingAppointment: upcoming,
                    countdownMs: homeProvider.countdownMs,
                    doctorName: doctorName,
                    doctorInitials: initialsFromName(doctorName),
                    onBookNow: () {
                      AppRouter.goDoctorSlots(context);
                    },
                    onJoinConsultation: upcoming != null
                        ? () => _joinConsultation(
                              homeProvider,
                              appointmentProvider,
                            )
                        : null,
                  ),
                  const SizedBox(height: 20),
                  PatientQuickActionsRow(
                    onBookVideo: () {
                      AppRouter.goDoctorSlots(context);
                    },
                    onMessage: () {
                      AppRouter.goChatConversation(context);
                    },
                    onMyMedicines: () {
                      AppRouter.goPrescriptions(context);
                    },
                    onLabResults: () {
                      AppRouter.goPrescriptions(context);
                    },
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Recent prescriptions',
                          style: AppTextStyles.heading4.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (lastPrescription != null)
                        GestureDetector(
                          onTap: () {
                            AppRouter.goPrescriptions(context);
                          },
                          child: Text(
                            'View all',
                            style: AppTextStyles.label.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (lastPrescription == null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        'No prescriptions yet.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    PatientRecentPrescriptionsTable(
                      prescription: lastPrescription,
                      onTap: () {
                        AppRouter.goPrescription(
                          context,
                          lastPrescription.appointmentId,
                        );
                      },
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
