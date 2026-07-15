import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_home_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/notification_provider.dart';
import '../../state/renewal_provider.dart';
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

class _DoctorHomeScreenState extends State<DoctorHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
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
          final pendingCount = stats.pendingCount;

          final appointments = homeProvider.todayAppointments;
          final nextAppointment =
              appointments.isNotEmpty ? appointments.first : null;
          final laterAppointments =
              appointments.length > 1 ? appointments.sublist(1) : const [];

          return SafeArea(
            child: RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 120.h),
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
                  SizedBox(height: 20.h),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.people_alt_rounded,
                          label: 'Patients',
                          value: '${stats.totalPatients}',
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.check_circle_outline_rounded,
                          label: 'Completed',
                          value: '${stats.completedToday}',
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => AppRouter.goDoctorEarnings(context),
                          child: _StatCard(
                            icon: AppIconly.wallet,
                            label: 'Earned',
                            value:
                                '\$${stats.dailyEarnings.toStringAsFixed(0)}',
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  if (homeProvider.errorMessage != null)
                    Padding(
                      padding: EdgeInsets.only(bottom: 16.h),
                      child: AppErrorBox(
                        message: homeProvider.errorMessage!,
                      ),
                    ),
                  _RenewalRequestsCard(
                    pendingCount: renewalProvider.pendingRequests.length,
                    onTap: () => AppRouter.goDoctorRenewals(context),
                  ),
                  SizedBox(height: 24.h),
                  Text(
                    'Up next',
                    style: AppTextStyles.heading4.copyWith(
                      color: AppColors.secondary,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  if (nextAppointment == null)
                    const _EmptyStateCard(
                      message: 'No upcoming appointments right now.',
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
                  SizedBox(height: 24.h),
                  Row(
                    children: [
                      Text(
                        'Later today',
                        style: AppTextStyles.heading4.copyWith(
                          color: AppColors.secondary,
                        ),
                      ),
                      if (laterAppointments.isNotEmpty) ...[
                        SizedBox(width: 8.w),
                        Text(
                          '· ${laterAppointments.length}',
                          style: AppTextStyles.heading4.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                      if (pendingCount > 0) ...[
                        SizedBox(width: 8.w),
                        Badge(label: Text('$pendingCount')),
                      ],
                    ],
                  ),
                  SizedBox(height: 12.h),
                  if (laterAppointments.isEmpty)
                    const _EmptyStateCard(
                      message: 'No other appointments scheduled today.',
                    )
                  else
                    ...laterAppointments.map((appointment) {
                      return Padding(
                        padding: EdgeInsets.only(bottom: 10.h),
                        child: DoctorAppointmentTile(
                          appointment: appointment,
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
                        ),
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

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 13.sp, color: AppColors.textMuted),
              SizedBox(width: 5.w),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 11.sp,
                    height: 1.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            value,
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontSize: 18.sp,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _RenewalRequestsCard extends StatelessWidget {
  const _RenewalRequestsCard({
    required this.pendingCount,
    required this.onTap,
  });

  final int pendingCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(
              Icons.medication_outlined,
              color: AppColors.textSecondary,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                'Prescription renewal requests',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.secondary,
                ),
              ),
            ),
            if (pendingCount > 0) ...[
              Badge(label: Text('$pendingCount')),
              SizedBox(width: 8.w),
            ],
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.divider),
      ),
      child: Text(
        message,
        style: AppTextStyles.bodySmall.copyWith(
          color: AppColors.textMuted,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
