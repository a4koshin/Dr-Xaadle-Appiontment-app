import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../models/enums/appointment_status.dart';
import '../../models/enums/payment_status.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'widgets/appointment_tile.dart';

class AppointmentsListScreen extends StatefulWidget {
  const AppointmentsListScreen({super.key});

  @override
  State<AppointmentsListScreen> createState() => _AppointmentsListScreenState();
}

class _AppointmentsListScreenState extends State<AppointmentsListScreen> {
  bool _showUpcoming = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final doctorProvider = context.read<DoctorProvider>();
    final appointmentProvider = context.read<AppointmentProvider>();
    await Future.wait([
      appointmentProvider.loadMyAppointments(),
      doctorProvider.loadProfile(),
    ]);
  }

  String _doctorName(DoctorProvider doctorProvider) {
    final user = doctorProvider.doctorUser;
    if (user != null && user.fullName.trim().isNotEmpty) {
      return user.fullName.trim();
    }
    return 'Dr. Xaadle';
  }

  bool _isUpcoming(AppointmentModel appointment) {
    if (appointment.status == AppointmentStatus.completed ||
        appointment.status == AppointmentStatus.cancelled ||
        appointment.status == AppointmentStatus.declined) {
      return false;
    }

    final diff = appointment.scheduledAt.difference(DateTime.now()).inMinutes;
    return diff >= -60;
  }

  void _joinConsultation(AppointmentModel appointment) {
    if (appointment.status == AppointmentStatus.approved) {
      final payment = appointment.payment;
      if (payment != null && payment.status == PaymentStatus.success) {
        AppRouter.goCall(context, appointment.id);
        return;
      }
    }

    AppRouter.goAppointment(context, appointment.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: Consumer2<AppointmentProvider, DoctorProvider>(
            builder: (context, appointmentProvider, doctorProvider, child) {
              if (appointmentProvider.isLoading &&
                  appointmentProvider.appointments.isEmpty) {
                return const AppLoadingSpinner(
                  message: 'Loading appointments...',
                );
              }

              final doctorName = _doctorName(doctorProvider);
              final upcoming = appointmentProvider.appointments
                  .where(_isUpcoming)
                  .toList()
                ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
              final past = appointmentProvider.appointments
                  .where((a) => !_isUpcoming(a))
                  .toList()
                ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

              final visible = _showUpcoming ? upcoming : past;

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                children: [
                  _VisitsHeader(),
                  const SizedBox(height: 20),
                  _VisitsTabBar(
                    showUpcoming: _showUpcoming,
                    onChanged: (upcoming) {
                      setState(() {
                        _showUpcoming = upcoming;
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  if (appointmentProvider.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: AppErrorBox(
                        message: appointmentProvider.errorMessage!,
                      ),
                    ),
                  if (visible.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: Text(
                          _showUpcoming
                              ? 'No upcoming visits.'
                              : 'No past visits yet.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    )
                  else
                    ...visible.map((appointment) {
                      final isUpcoming = _isUpcoming(appointment);
                      return AppointmentTile(
                        appointment: appointment,
                        doctorName: doctorName,
                        isUpcoming: isUpcoming,
                        onTap: () {
                          AppRouter.goAppointment(context, appointment.id);
                        },
                        onJoin: isUpcoming
                            ? () => _joinConsultation(appointment)
                            : null,
                      );
                    }),
                  if (_showUpcoming) ...[
                    const SizedBox(height: 8),
                    _BookAnotherButton(
                      onPressed: () => AppRouter.goDoctorSlots(context),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _VisitsHeader extends StatelessWidget {
  const _VisitsHeader();

  @override
  Widget build(BuildContext context) {
    return Text(
      'My appointments',
      style: AppTextStyles.heading2.copyWith(
        color: AppColors.secondary,
        fontWeight: FontWeight.w700,
        fontSize: 22,
      ),
    );
  }
}

class _VisitsTabBar extends StatelessWidget {
  const _VisitsTabBar({
    required this.showUpcoming,
    required this.onChanged,
  });

  final bool showUpcoming;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabChip(
              label: 'Upcoming',
              isSelected: showUpcoming,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _TabChip(
              label: 'Past',
              isSelected: !showUpcoming,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTextStyles.label.copyWith(
            color: isSelected ? AppColors.secondary : AppColors.textMuted,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _BookAnotherButton extends StatelessWidget {
  const _BookAnotherButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              '+ Book another appointment',
              textAlign: TextAlign.center,
              style: AppTextStyles.label.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
