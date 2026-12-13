import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_fonts.dart';
import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_responsive.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../models/enums/appointment_status.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_home_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/notification_provider.dart';
import '../../state/renewal_provider.dart';
import '../../utils/banner_expiry_scheduler.dart';
import '../../widgets/app_error_dialog.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import '../patient/patient_formatters.dart';
import 'doctor_shell.dart';
import 'widgets/doctor_appointment_tile.dart';
import 'widgets/doctor_home_header.dart';
import 'widgets/doctor_inbox_row.dart';
import 'widgets/doctor_quick_actions.dart';
import 'widgets/doctor_today_stats.dart';
import 'widgets/doctor_up_next_card.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorHomeScreen extends StatefulWidget {
  const DoctorHomeScreen({super.key});

  @override
  State<DoctorHomeScreen> createState() => _DoctorHomeScreenState();
}

class _DoctorHomeScreenState extends State<DoctorHomeScreen>
    with WidgetsBindingObserver {
  final BannerExpiryScheduler _bannerExpiry = BannerExpiryScheduler();

  /// Set on resume so [BannerExpiryScheduler.ensure] recomputes delay vs now.
  bool _forceBannerRearm = false;
  String? _bannerAppointmentId;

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
    setState(() {});
    _loadData();
  }

  Future<void> _loadData() async {
    final homeProvider = context.read<DoctorHomeProvider>();
    final doctorProvider = context.read<DoctorProvider>();
    final appointmentProvider = context.read<AppointmentProvider>();
    final renewalProvider = context.read<RenewalProvider>();
    final notificationProvider = context.read<NotificationProvider>();

    await Future.wait([
      homeProvider.loadHome(),
      doctorProvider.loadProfile(),
      notificationProvider.loadNotifications(),
    ]);
    if (!mounted) {
      return;
    }
    await appointmentProvider.loadPendingAppointments();
    if (!mounted) {
      return;
    }
    await renewalProvider.loadPendingRequests();
    if (!mounted) {
      return;
    }
    await _presentHomeErrorIfNeeded(homeProvider);
  }

  Future<void> _presentHomeErrorIfNeeded(
    DoctorHomeProvider homeProvider,
  ) async {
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

  void _armBannerExpiry(AppointmentModel? next) {
    final force = _forceBannerRearm;
    _forceBannerRearm = false;
    _bannerExpiry.ensure(
      expiry: next?.scheduledAt,
      force: force,
      isMounted: () => mounted,
      onExpired: () {
        setState(() {});
      },
    );
  }

  AppointmentModel? _firstPending(List<AppointmentModel> appointments) {
    for (final appointment in appointments) {
      if (appointment.status == AppointmentStatus.pending) {
        return appointment;
      }
    }
    return null;
  }

  void _scheduleBannerExpiry(AppointmentModel? next) {
    final nextId = next?.id;
    if (!_forceBannerRearm && _bannerAppointmentId == nextId) {
      return;
    }
    _bannerAppointmentId = nextId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _armBannerExpiry(next);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      body: Consumer3<DoctorHomeProvider, AppointmentProvider, RenewalProvider>(
        builder:
            (
              context,
              homeProvider,
              appointmentProvider,
              renewalProvider,
              child,
            ) {
              return Selector<
                DoctorProvider,
                ({String name, String? avatarUrl})
              >(
                selector: (_, doctorProvider) {
                  final user = doctorProvider.doctorUser;
                  final name = user?.fullName.trim().isNotEmpty == true
                      ? user!.fullName.trim()
                      : 'Dr. Xaadle';
                  return (name: name, avatarUrl: user?.displayAvatarUrl);
                },
                builder: (context, doctorInfo, child) {
                  if (homeProvider.isLoading &&
                      homeProvider.todayAppointments.isEmpty) {
                    return const AppLoadingSpinner(
                      message: 'Loading dashboard...',
                    );
                  }

                  final stats = homeProvider.stats;

                  final upcoming = mergeAppointmentsForDoctorDashboard(
                    fromHomeList: homeProvider.todayAppointments,
                    fromProvider: appointmentProvider.pendingAppointments,
                  );
                  final nextAppointment = upcoming.isNotEmpty
                      ? upcoming.first
                      : null;
                  final laterAppointments = upcoming.length > 1
                      ? upcoming.sublist(1)
                      : const <AppointmentModel>[];
                  _scheduleBannerExpiry(nextAppointment);

                  final pendingCount = stats.pendingCount;
                  final renewalCount = renewalProvider.pendingRequests.length;
                  final showInbox = pendingCount > 0 || renewalCount > 0;
                  final firstPending =
                      _firstPending(appointmentProvider.pendingAppointments) ??
                      _firstPending(homeProvider.todayAppointments);

                  return SafeArea(
                    bottom: false,
                    child: RefreshIndicator(
                      onRefresh: _loadData,
                      child: AppResponsive.constrainContent(
                        child: ListView(
                          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 120.h),
                          children: [
                            DoctorHomeHeader(
                              doctorName: doctorInfo.name,
                              avatarUrl: doctorInfo.avatarUrl,
                              hasUnreadNotifications:
                                  context
                                      .watch<NotificationProvider>()
                                      .unreadCount >
                                  0,
                              onAvatarTap: () =>
                                  DoctorShellTabs.goTo(context, 3),
                              onNotificationTap: () {
                                AppRouter.goNotifications(context);
                              },
                            ),
                            SizedBox(height: 22.h),
                            _SectionHeader(
                              label: 'Next patient',
                              trailing: nextAppointment != null
                                  ? formatHeroTime(nextAppointment.scheduledAt)
                                  : null,
                            ),
                            SizedBox(height: 12.h),
                            if (nextAppointment == null)
                              DoctorClearScheduleCard(
                                onManageSchedule: () {
                                  AppRouter.goDoctorAvailability(context);
                                },
                              )
                            else
                              DoctorUpNextCard(
                                appointment: nextAppointment,
                                onChart: () {
                                  AppRouter.goAppointment(
                                    context,
                                    nextAppointment.id,
                                  );
                                },
                                onStart: canJoinAvCall(nextAppointment)
                                    ? () {
                                        AppRouter.goCall(
                                          context,
                                          nextAppointment.id,
                                        );
                                      }
                                    : null,
                              ),
                            SizedBox(height: 24.h),
                            DoctorTodayStats(
                              upcomingCount: upcoming.length,
                              completed: '${stats.completedToday}',
                              earned:
                                  '\$${stats.dailyEarnings.toStringAsFixed(0)}',
                              patients: '${stats.totalPatients}',
                              onEarnedTap: () =>
                                  AppRouter.goDoctorReports(context),
                              onPatientsTap: () =>
                                  DoctorShellTabs.goTo(context, 1),
                            ),
                            SizedBox(height: 24.h),
                            DoctorQuickActions(
                              onSchedule: () =>
                                  AppRouter.goDoctorAvailability(context),
                              onPatients: () =>
                                  DoctorShellTabs.goTo(context, 1),
                              onEarnings: () =>
                                  AppRouter.goDoctorReports(context),
                              onMessages: () =>
                                  DoctorShellTabs.goTo(context, 2),
                            ),
                            if (showInbox) ...[
                              SizedBox(height: 24.h),
                              const _SectionHeader(label: 'Needs attention'),
                              SizedBox(height: 12.h),
                              if (pendingCount > 0) ...[
                                DoctorInboxRow(
                                  icon: AppIconly.calendar,
                                  title: 'Visit requests',
                                  subtitle: pendingCount == 1
                                      ? '1 patient waiting for approval'
                                      : '$pendingCount patients waiting for approval',
                                  count: pendingCount,
                                  onTap: () {
                                    if (firstPending != null) {
                                      AppRouter.goAppointment(
                                        context,
                                        firstPending.id,
                                      );
                                      return;
                                    }
                                    DoctorShellTabs.goTo(context, 1);
                                  },
                                ),
                                if (renewalCount > 0) SizedBox(height: 10.h),
                              ],
                              if (renewalCount > 0)
                                DoctorInboxRow(
                                  icon: AppIconly.medicines,
                                  title: 'Prescription renewals',
                                  subtitle: renewalCount == 1
                                      ? '1 pending request'
                                      : '$renewalCount pending requests',
                                  count: renewalCount,
                                  onTap: () =>
                                      AppRouter.goDoctorRenewals(context),
                                ),
                            ],
                            SizedBox(height: 28.h),
                            _SectionHeader(
                              label: 'Schedule',
                              trailing: laterAppointments.isNotEmpty
                                  ? '${laterAppointments.length} more'
                                  : upcoming.isEmpty
                                  ? null
                                  : 'Up next only',
                            ),
                            SizedBox(height: 4.h),
                            if (laterAppointments.isEmpty)
                              Padding(
                                padding: EdgeInsets.only(top: 12.h),
                                child: Text(
                                  nextAppointment == null
                                      ? 'No visits scheduled.'
                                      : 'No other visits after this one.',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              )
                            else
                              ...laterAppointments.map((appointment) {
                                return DoctorAppointmentTile(
                                  appointment: appointment,
                                  showDivider:
                                      appointment != laterAppointments.last,
                                  onTap: () {
                                    AppRouter.goAppointment(
                                      context,
                                      appointment.id,
                                    );
                                  },
                                  onJoin: canJoinAvCall(appointment)
                                      ? () {
                                          AppRouter.goCall(
                                            context,
                                            appointment.id,
                                          );
                                        }
                                      : null,
                                );
                              }),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontWeight: AppFonts.light,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
              fontSize: 13.sp,
            ),
          ),
      ],
    );
  }
}
