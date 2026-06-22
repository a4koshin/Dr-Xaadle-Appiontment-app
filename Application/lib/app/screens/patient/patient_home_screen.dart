import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../models/enums/appointment_status.dart';
import '../../state/appointment_provider.dart';
import '../../state/doctor_provider.dart';
import '../../state/patient_home_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../../router/app_router.dart';
import 'patient_formatters.dart';
import 'widgets/appointment_tile.dart';
import 'widgets/doctor_info_card.dart';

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
    final homeProvider = context.read<PatientHomeProvider>();
    final doctorProvider = context.read<DoctorProvider>();
    final appointmentProvider = context.read<AppointmentProvider>();

    await homeProvider.loadHome();
    await doctorProvider.loadProfile();
    await appointmentProvider.loadMyAppointments();
  }

  List<AppointmentModel> _upcomingAppointments(AppointmentProvider provider) {
    final now = DateTime.now();
    final upcoming = <AppointmentModel>[];

    for (final appointment in provider.appointments) {
      if (appointment.scheduledAt.isAfter(now) &&
          appointment.status != AppointmentStatus.cancelled &&
          appointment.status != AppointmentStatus.declined) {
        upcoming.add(appointment);
      }
    }

    upcoming.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return upcoming;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            onPressed: () {
              AppRouter.goNotifications(context);
            },
            icon: Consumer<PatientHomeProvider>(
              builder: (context, homeProvider, child) {
                final count = homeProvider.unreadNotificationCount;
                if (count > 0) {
                  return Badge(
                    label: Text('$count'),
                    child: const Icon(Icons.notifications_outlined),
                  );
                }
                return const Icon(Icons.notifications_outlined);
              },
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: Consumer3<PatientHomeProvider, DoctorProvider, AppointmentProvider>(
          builder: (context, homeProvider, doctorProvider, appointmentProvider, child) {
            if (homeProvider.isLoading && doctorProvider.doctorUser == null) {
              return const AppLoadingSpinner(message: 'Loading home...');
            }

            final doctor = doctorProvider.doctorUser?.doctorProfile;
            final upcoming = _upcomingAppointments(appointmentProvider);
            final lastPrescription = homeProvider.lastPrescription;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                if (homeProvider.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AppErrorBox(message: homeProvider.errorMessage!),
                  ),
                if (doctor != null) ...[
                  DoctorInfoCard(
                    doctor: doctor,
                    onTap: () {
                      AppRouter.goDoctorProfile(context);
                    },
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    label: 'Book Appointment',
                    icon: Icons.calendar_today_rounded,
                    onPressed: () {
                      AppRouter.goDoctorSlots(context);
                    },
                  ),
                  const SizedBox(height: 28),
                ],
                Text('Upcoming appointments', style: AppTextStyles.heading4),
                const SizedBox(height: 12),
                if (upcoming.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'No upcoming appointments yet.',
                      style: AppTextStyles.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...upcoming.take(3).map((appointment) {
                    return AppointmentTile(
                      appointment: appointment,
                      onTap: () {
                        AppRouter.goAppointment(context, appointment.id);
                      },
                    );
                  }),
                if (upcoming.length > 3) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      AppRouter.goAppointmentsMy(context);
                    },
                    child: const Text('View all appointments'),
                  ),
                ],
                const SizedBox(height: 28),
                Text('Recent prescription', style: AppTextStyles.heading4),
                const SizedBox(height: 12),
                if (lastPrescription == null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'No prescriptions yet.',
                      style: AppTextStyles.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () {
                      AppRouter.goPrescription(
                        context,
                        lastPrescription.appointmentId,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lastPrescription.diagnosis,
                            style: AppTextStyles.label,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${lastPrescription.medications.length} medication(s)',
                            style: AppTextStyles.bodySmall,
                          ),
                          if (lastPrescription.createdAt != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              formatShortDate(lastPrescription.createdAt!),
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
