import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/appointment_provider.dart';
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppointmentProvider>().loadMyAppointments();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('My appointments'),
      ),
      body: RefreshIndicator(
        onRefresh: () {
          return context.read<AppointmentProvider>().loadMyAppointments();
        },
        child: Consumer<AppointmentProvider>(
          builder: (context, appointmentProvider, child) {
            if (appointmentProvider.isLoading &&
                appointmentProvider.appointments.isEmpty) {
              return const AppLoadingSpinner(message: 'Loading appointments...');
            }

            if (appointmentProvider.errorMessage != null &&
                appointmentProvider.appointments.isEmpty) {
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: AppErrorBox(
                      message: appointmentProvider.errorMessage!,
                    ),
                  ),
                ],
              );
            }

            final appointments = [...appointmentProvider.appointments];
            appointments.sort(
              (a, b) => b.scheduledAt.compareTo(a.scheduledAt),
            );

            if (appointments.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 80),
                  Center(
                    child: Text(
                      'No appointments yet.',
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                ],
              );
            }

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (appointmentProvider.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AppErrorBox(
                      message: appointmentProvider.errorMessage!,
                    ),
                  ),
                ...appointments.map((appointment) {
                  return AppointmentTile(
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
