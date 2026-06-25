import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../models/prescription_model.dart';
import '../../state/appointment_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/patient_home_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'patient_formatters.dart';
import 'widgets/patient_hero_card.dart';
import 'widgets/patient_home_card_carousel.dart';
import 'widgets/patient_home_header.dart';
import 'widgets/patient_quick_actions_row.dart';
import 'widgets/patient_recent_prescriptions_table.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  bool _prescriptionsVisible = true;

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

    await Future.wait([
      homeProvider.loadHome(),
      doctorProvider.loadProfile(),
      appointmentProvider.loadMyAppointments(),
    ]);
  }

  void _joinConsultation(AppointmentModel upcoming) {
    if (canJoinVideoCall(upcoming)) {
      AppRouter.goCall(context, upcoming.id);
      return;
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

              final upcoming = resolveUpcomingPatientAppointment(
                fromHome: homeProvider.upcomingAppointment,
                fromAppointments: appointmentProvider.appointments,
              );
              final countdownMs = upcoming != null
                  ? (homeProvider.upcomingAppointment?.id == upcoming.id
                      ? homeProvider.countdownMs
                      : null) ??
                      countdownMsForAppointment(upcoming)
                  : null;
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
                  if (upcoming != null)
                    PatientHeroCard(
                      appointment: upcoming,
                      countdownMs: countdownMs,
                      doctorName: doctorName,
                      doctorInitials: initialsFromName(doctorName),
                      doctorAvatarUrl:
                          doctorProvider.doctorUser?.doctorProfile?.avatarUrl,
                      onJoinConsultation: () => _joinConsultation(upcoming),
                    )
                  else
                    PatientHomeCardCarousel(
                      onBookNow: () {
                        AppRouter.goDoctorSlots(context);
                      },
                    ),
                  const SizedBox(height: 20),
                  PatientQuickActionsRow(
                    onBookVideo: () {
                      AppRouter.goDoctorSlots(context);
                    },
                    onMessage: () {
                      if (upcoming != null && canChatOnAppointment(upcoming)) {
                        AppRouter.goChatConversation(context, upcoming.id);
                      } else {
                        AppRouter.goPatientChatTab(context);
                      }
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
                          ),
                        ),
                      ),
                      if (lastPrescription != null) ...[
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _prescriptionsVisible = !_prescriptionsVisible;
                              });
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                _prescriptionsVisible
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {
                            AppRouter.goPrescriptions(context);
                          },
                          child: Text(
                            'View all',
                            style: AppTextStyles.label.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (lastPrescription == null)
                    Text(
                      'No prescriptions yet.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    )
                  else
                    _RecentPrescriptionsContent(
                      prescription: lastPrescription,
                      isVisible: _prescriptionsVisible,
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

class _RecentPrescriptionsContent extends StatelessWidget {
  const _RecentPrescriptionsContent({
    required this.prescription,
    required this.isVisible,
    required this.onTap,
  });

  final PrescriptionModel prescription;
  final bool isVisible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (prescription.diagnosis.trim().isNotEmpty) ...[
          Text(
            prescription.diagnosis,
            style: AppTextStyles.label.copyWith(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
        ],
        PatientRecentPrescriptionsTable(
          prescription: prescription,
          showChevron: true,
          onTap: onTap,
        ),
      ],
    );

    if (isVisible) {
      return content;
    }

    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
      child: AbsorbPointer(
        child: content,
      ),
    );
  }
}
