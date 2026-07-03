import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_home_provider.dart';
import '../../state/renewal_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'widgets/doctor_appointment_tile.dart';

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
    final appointmentProvider = context.read<AppointmentProvider>();
    final renewalProvider = context.read<RenewalProvider>();

    await homeProvider.loadHome();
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
      appBar: AppBar(
        title: const Text('Doctor dashboard'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: Consumer3<DoctorHomeProvider, AppointmentProvider, RenewalProvider>(
          builder: (context, homeProvider, appointmentProvider, renewalProvider, child) {
            if (homeProvider.isLoading && homeProvider.todayAppointments.isEmpty) {
              return const AppLoadingSpinner(message: 'Loading dashboard...');
            }

            final stats = homeProvider.stats;
            final pendingCount = stats.pendingCount;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                if (homeProvider.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AppErrorBox(message: homeProvider.errorMessage!),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Today',
                        value: '${stats.confirmedToday}',
                        subtitle: 'confirmed',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        label: 'Completed',
                        value: '${stats.completedToday}',
                        subtitle: 'today',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Earnings',
                        value: '\$${stats.dailyEarnings.toStringAsFixed(0)}',
                        subtitle: 'today',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        label: 'Pending',
                        value: '$pendingCount',
                        subtitle: 'requests',
                        highlight: pendingCount > 0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _RenewalRequestsCard(
                  pendingCount: renewalProvider.pendingRequests.length,
                  onTap: () => AppRouter.goDoctorRenewals(context),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Text("Today's appointments", style: AppTextStyles.heading4),
                    if (pendingCount > 0) ...[
                      const SizedBox(width: 8),
                      Badge(label: Text('$pendingCount')),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                if (homeProvider.todayAppointments.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.fieldFill,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'No appointments scheduled for today.',
                      style: AppTextStyles.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...homeProvider.todayAppointments.map((appointment) {
                    return DoctorAppointmentTile(
                      appointment: appointment,
                      onTap: () {
                        AppRouter.goAppointment(context, appointment.id);
                      },
                    );
                  }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    this.highlight = false,
  });

  final String label;
  final String value;
  final String subtitle;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? AppColors.warningLight : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight ? AppColors.warning : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: 6),
          Text(value, style: AppTextStyles.heading3),
          Text(subtitle, style: AppTextStyles.bodySmall),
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
