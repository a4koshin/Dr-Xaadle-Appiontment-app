import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_responsive.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../models/prescription_model.dart';
import '../../state/appointment_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/patient_home_provider.dart';
import '../../utils/banner_expiry_scheduler.dart';
import '../../widgets/app_error_dialog.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../l10n/app_localizations.dart';
import '../../../router/app_router.dart';
import 'patient_formatters.dart';
import 'widgets/doctor_avatar.dart';
import 'widgets/patient_hero_card.dart';
import 'widgets/patient_home_card_carousel.dart';
import 'widgets/patient_home_header.dart';
import 'widgets/patient_quick_actions_row.dart';
import 'widgets/patient_recent_prescriptions_table.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen>
    with WidgetsBindingObserver {
  bool _prescriptionsVisible = false;
  final BannerExpiryScheduler _bannerExpiry = BannerExpiryScheduler();

  /// Set on resume so [BannerExpiryScheduler.ensure] recomputes delay vs now.
  bool _forceBannerRearm = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bannerExpiry.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) {
      return;
    }
    _onAppResumed();
  }

  /// After background / sleep / clock skew: recalculate banner vs DateTime.now().
  void _onAppResumed() {
    _bannerExpiry.cancel();
    _forceBannerRearm = true;
    // Immediate local recompute (hero ↔ carousel) without waiting on network.
    setState(() {});
    // Existing lightweight home/appointments refresh.
    _loadData();
  }

  /// Arms a one-shot timer so the hero → carousel switch happens at scheduledAt.
  void _armBannerExpiry(AppointmentModel? upcoming) {
    final force = _forceBannerRearm;
    _forceBannerRearm = false;
    _bannerExpiry.ensure(
      expiry: upcoming?.scheduledAt,
      force: force,
      isMounted: () => mounted,
      onExpired: () {
        // Local rebuild only — no network round-trip.
        setState(() {});
      },
    );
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
    if (!mounted) {
      return;
    }
    await _presentHomeErrorIfNeeded(homeProvider);
  }

  Future<void> _presentHomeErrorIfNeeded(PatientHomeProvider homeProvider) async {
    final action = await AppErrorDialog.presentLoadError(
      context,
      message: homeProvider.errorMessage,
      clearError: homeProvider.clearError,
    );
    if (!mounted) {
      return;
    }
    if (action == AppErrorDialogAction.retry) {
      await _loadData();
    }
  }

  void _joinConsultation(AppointmentModel upcoming) {
    if (canJoinAvCall(upcoming)) {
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
              final l10n = AppLocalizations.of(context);

              if (homeProvider.isLoading && doctorProvider.doctorUser == null) {
                return AppLoadingSpinner(message: l10n.loadingHome);
              }

              final upcoming = resolveUpcomingPatientAppointment(
                fromHome: homeProvider.upcomingAppointment,
                fromAppointments: appointmentProvider.appointments,
              );
              _armBannerExpiry(upcoming);

              final lastPrescription = homeProvider.lastPrescription;
              final user = authProvider.currentUser;
              final fullName = user?.fullName ?? 'Patient';
              final doctorName = _doctorName(doctorProvider);

              return AppResponsive.constrainContent(
                child: ListView(
                padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 120.h),
                children: [
                  PatientHomeHeader(
                    fullName: fullName,
                    userId: user?.id,
                    avatarUrl: user?.displayAvatarUrl,
                    hasUnreadNotifications:
                        homeProvider.unreadNotificationCount > 0,
                    onNotificationTap: () {
                      AppRouter.goNotifications(context);
                    },
                  ),
                  SizedBox(height: 20.h),
                  if (upcoming != null)
                    PatientHeroCard(
                      appointment: upcoming,
                      doctorName: doctorName,
                      doctorInitials: initialsFromName(doctorName),
                      doctorAvatarUrl: doctorAvatarUrl(doctorProvider),
                      onJoinConsultation: () => _joinConsultation(upcoming),
                    )
                  else
                    PatientHomeCardCarousel(
                      onBookNow: () {
                        AppRouter.goDoctorSlots(context);
                      },
                    ),
                  SizedBox(height: 20.h),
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
                  SizedBox(height: 24.h),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.recentPrescriptions,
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
                            borderRadius: BorderRadius.circular(8.r),
                            child: Padding(
                              padding: EdgeInsets.all(6.w),
                              child: Icon(
                                _prescriptionsVisible
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20.sp,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 4.w),
                        GestureDetector(
                          onTap: () {
                            AppRouter.goPrescriptions(context);
                          },
                          child: Text(
                            l10n.viewAll,
                            style: AppTextStyles.label.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 12.h),
                  if (lastPrescription == null)
                    Text(
                      l10n.noPrescriptionsYet,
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
              ),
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
              fontSize: 13.sp,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 10.h),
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
