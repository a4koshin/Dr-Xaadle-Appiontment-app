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

  Future<void> _toggleAccepting(bool value) async {
    await context.read<DoctorProvider>().toggleAcceptingStatus(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.secondary,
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
          final isAccepting =
              doctorUser?.doctorProfile?.isAcceptingConsultations ?? true;
          final stats = homeProvider.stats;
          final pendingCount = stats.pendingCount;

          final appointments = homeProvider.todayAppointments;
          final nextAppointment =
              appointments.isNotEmpty ? appointments.first : null;
          final laterAppointments =
              appointments.length > 1 ? appointments.sublist(1) : const [];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DoctorHomeHeader(
                        doctorName: doctorName,
                        avatarUrl: avatarUrl,
                        hasUnreadNotifications:
                            context.watch<NotificationProvider>().unreadCount >
                                0,
                        onNotificationTap: () {
                          AppRouter.goNotifications(context);
                        },
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _DarkStatCard(
                              icon: Icons.people_alt_rounded,
                              label: 'PATIENTS',
                              value: '${stats.totalPatients}',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _DarkStatCard(
                              icon: Icons.check_circle_outline_rounded,
                              label: 'COMPLETED',
                              value: '${stats.completedToday}',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _DarkStatCard(
                              icon: AppIconly.wallet,
                              label: 'EARNED',
                              value:
                                  '\$${stats.dailyEarnings.toStringAsFixed(0)}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: RefreshIndicator(
                      onRefresh: _loadData,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                        children: [
                          if (homeProvider.errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: AppErrorBox(
                                message: homeProvider.errorMessage!,
                              ),
                            ),
                          _AcceptingStatusCard(
                            isAccepting: isAccepting,
                            isSaving: doctorProvider.isLoading,
                            onChanged: _toggleAccepting,
                          ),
                          const SizedBox(height: 20),
                          _RenewalRequestsCard(
                            pendingCount: renewalProvider.pendingRequests.length,
                            onTap: () => AppRouter.goDoctorRenewals(context),
                          ),
                          const SizedBox(height: 28),
                          Text('Up next', style: AppTextStyles.heading4),
                          const SizedBox(height: 12),
                          if (nextAppointment == null)
                            _EmptyStateCard(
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
                          const SizedBox(height: 28),
                          Row(
                            children: [
                              Text(
                                'Later today',
                                style: AppTextStyles.heading4,
                              ),
                              if (laterAppointments.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Text(
                                  '· ${laterAppointments.length}',
                                  style: AppTextStyles.heading4.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                              if (pendingCount > 0) ...[
                                const SizedBox(width: 8),
                                Badge(label: Text('$pendingCount')),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (laterAppointments.isEmpty)
                            _EmptyStateCard(
                              message: 'No other appointments scheduled today.',
                            )
                          else
                            ...laterAppointments.map((appointment) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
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
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DarkStatCard extends StatelessWidget {
  const _DarkStatCard({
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.heroBadge,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: AppColors.heroMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.heroMuted,
                    fontSize: 10,
                    letterSpacing: 0.4,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.heading3.copyWith(
              color: AppColors.textOnSecondary,
              fontSize: 22,
            ),
          ),
        ],
      ),
    );
  }
}

class _AcceptingStatusCard extends StatelessWidget {
  const _AcceptingStatusCard({
    required this.isAccepting,
    required this.isSaving,
    required this.onChanged,
  });

  final bool isAccepting;
  final bool isSaving;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isAccepting ? AppColors.primary : AppColors.textMuted,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAccepting ? "You're online" : "You're offline",
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAccepting
                      ? 'Accepting consultations'
                      : 'Not accepting new consultations',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: isAccepting,
            onChanged: isSaving ? null : onChanged,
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
    final highlight = pendingCount > 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: highlight ? AppColors.warningLight : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: highlight ? AppColors.warning : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.medication_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Prescription renewal requests',
                style: AppTextStyles.label,
              ),
            ),
            if (highlight) ...[
              Badge(label: Text('$pendingCount')),
              const SizedBox(width: 8),
            ],
            const Icon(Icons.chevron_right_rounded),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: AppTextStyles.bodySmall,
        textAlign: TextAlign.center,
      ),
    );
  }
}
