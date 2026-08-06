import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_fonts.dart';
import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_home_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/notification_provider.dart';
import '../../state/renewal_provider.dart';
import '../../utils/banner_expiry_scheduler.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import '../patient/patient_formatters.dart';
import 'widgets/doctor_appointment_tile.dart';
import 'widgets/doctor_home_header.dart';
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
    // Immediate local recompute (next patient or empty) without waiting on network.
    setState(() {});
    // Existing home / appointments refresh.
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
  }

  void _armBannerExpiry(AppointmentModel? next) {
    final force = _forceBannerRearm;
    _forceBannerRearm = false;
    _bannerExpiry.ensure(
      expiry: next?.scheduledAt,
      force: force,
      isMounted: () => mounted,
      onExpired: () {
        // Advance to next future patient (or empty banner) without refetch.
        setState(() {});
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      body: Consumer4<DoctorHomeProvider, DoctorProvider, AppointmentProvider,
          RenewalProvider>(
        builder: (
          context,
          homeProvider,
          doctorProvider,
          appointmentProvider,
          renewalProvider,
          child,
        ) {
          if (homeProvider.isLoading && homeProvider.todayAppointments.isEmpty) {
            return const AppLoadingSpinner(message: 'Loading dashboard...');
          }

          final doctorUser = doctorProvider.doctorUser;
          final doctorName = doctorUser?.fullName.trim().isNotEmpty == true
              ? doctorUser!.fullName.trim()
              : 'Dr. Xaadle';
          final avatarUrl = doctorUser?.doctorProfile?.avatarUrl;
          final stats = homeProvider.stats;

          // Only future PENDING/APPROVED; provider list overlays home cache.
          final upcoming = mergeAppointmentsForBanner(
            fromHomeList: homeProvider.todayAppointments,
            fromProvider: appointmentProvider.appointments,
          );
          final nextAppointment =
              upcoming.isNotEmpty ? upcoming.first : null;
          final laterAppointments = upcoming.length > 1
              ? upcoming.sublist(1)
              : const <AppointmentModel>[];
          _armBannerExpiry(nextAppointment);

          return SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 120.h),
                children: [
                  DoctorHomeHeader(
                    doctorName: doctorName,
                    avatarUrl: avatarUrl,
                    hasUnreadNotifications:
                        context.watch<NotificationProvider>().unreadCount > 0,
                    onNotificationTap: () {
                      AppRouter.goNotifications(context);
                    },
                  ),
                  if (homeProvider.errorMessage != null) ...[
                    SizedBox(height: 16.h),
                    AppErrorBox(
                      message: homeProvider.errorMessage!,
                    ),
                  ],
                  SizedBox(height: 24.h),

                  // 1) Primary focus — next patient
                  _SectionHeader(
                    label: 'Next patient',
                    trailing: nextAppointment != null
                        ? formatHeroTime(nextAppointment.scheduledAt)
                        : null,
                  ),
                  SizedBox(height: 12.h),
                  if (nextAppointment == null)
                    const _EmptyState(
                      message: 'Your schedule is clear for now.',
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
                      onStart: canJoinVideoCall(nextAppointment)
                          ? () {
                              AppRouter.goCall(
                                context,
                                nextAppointment.id,
                              );
                            }
                          : null,
                    ),

                  SizedBox(height: 28.h),

                  // 2) Quiet day snapshot (no boxed cards)
                  _DaySnapshot(
                    upcomingCount: upcoming.length,
                    completed: '${stats.completedToday}',
                    earned: '\$${stats.dailyEarnings.toStringAsFixed(0)}',
                    onEarnedTap: () => AppRouter.goDoctorEarnings(context),
                  ),

                  // 3) Inbox — only when there is something to do
                  if (renewalProvider.pendingRequests.isNotEmpty) ...[
                    SizedBox(height: 8.h),
                    _RenewalRequestsRow(
                      pendingCount: renewalProvider.pendingRequests.length,
                      onTap: () => AppRouter.goDoctorRenewals(context),
                    ),
                  ],

                  SizedBox(height: 28.h),

                  // 4) Rest of today's queue
                  _SectionHeader(
                    label: 'Schedule',
                    trailing: laterAppointments.isNotEmpty
                        ? '${laterAppointments.length} more'
                        : null,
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
                        showDivider: appointment != laterAppointments.last,
                        onTap: () {
                          AppRouter.goAppointment(
                            context,
                            appointment.id,
                          );
                        },
                        onJoin: canJoinVideoCall(appointment)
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

class _DaySnapshot extends StatelessWidget {
  const _DaySnapshot({
    required this.upcomingCount,
    required this.completed,
    required this.earned,
    required this.onEarnedTap,
  });

  final int upcomingCount;
  final String completed;
  final String earned;
  final VoidCallback onEarnedTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Today',
          style: AppTextStyles.heading4.copyWith(
            color: AppColors.secondary,
            fontWeight: AppFonts.light,
          ),
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _SnapshotItem(
                value: '$upcomingCount',
                label: 'Upcoming',
              ),
            ),
            Expanded(
              child: _SnapshotItem(
                value: completed,
                label: 'Done',
              ),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onEarnedTap,
                child: _SnapshotItem(
                  value: earned,
                  label: 'Earned',
                  emphasize: true,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SnapshotItem extends StatelessWidget {
  const _SnapshotItem({
    required this.value,
    required this.label,
    this.emphasize = false,
  });

  final String value;
  final String label;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.body.copyWith(
            color: emphasize ? AppColors.primary : AppColors.secondary,
            fontSize: 20.sp,
            fontWeight: AppFonts.light,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textMuted,
            fontSize: 12.sp,
          ),
        ),
      ],
    );
  }
}

class _RenewalRequestsRow extends StatelessWidget {
  const _RenewalRequestsRow({
    required this.pendingCount,
    required this.onTap,
  });

  final int pendingCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                Icons.medication_outlined,
                color: AppColors.primary,
                size: 20.sp,
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prescription renewals',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.secondary,
                      fontSize: 15.sp,
                      fontWeight: AppFonts.light,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    pendingCount > 0
                        ? '$pendingCount pending request${pendingCount == 1 ? '' : 's'}'
                        : 'No pending requests',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 12.sp,
                    ),
                  ),
                ],
              ),
            ),
            if (pendingCount > 0) ...[
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  '$pendingCount',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryDark,
                    fontSize: 12.sp,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
            ],
            Icon(
              AppIconly.chevronRight,
              size: 18.sp,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 20.h),
      child: Text(
        message,
        style: AppTextStyles.bodySmall.copyWith(
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
