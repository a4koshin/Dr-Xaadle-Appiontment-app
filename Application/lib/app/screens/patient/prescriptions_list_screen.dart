import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../models/prescription_model.dart';
import '../../state/appointment_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'patient_formatters.dart';
import '../../../router/app_router.dart';

class PrescriptionsListScreen extends StatefulWidget {
  const PrescriptionsListScreen({super.key});

  @override
  State<PrescriptionsListScreen> createState() =>
      _PrescriptionsListScreenState();
}

class _PrescriptionsListScreenState extends State<PrescriptionsListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppointmentProvider>().loadMyAppointments();
    });
  }

  List<_PrescriptionItem> _buildItems(List<AppointmentModel> appointments) {
    final items = <_PrescriptionItem>[];

    for (final appointment in appointments) {
      final prescription = appointment.prescription;
      if (prescription != null) {
        items.add(
          _PrescriptionItem(
            appointmentId: appointment.id,
            prescription: prescription,
          ),
        );
      }
    }

    items.sort((a, b) {
      final aDate = a.prescription.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.prescription.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    return items;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Prescriptions'),
      ),
      body: RefreshIndicator(
        onRefresh: () {
          return context.read<AppointmentProvider>().loadMyAppointments();
        },
        child: Consumer<AppointmentProvider>(
          builder: (context, appointmentProvider, child) {
            if (appointmentProvider.isLoading &&
                appointmentProvider.appointments.isEmpty) {
              return const AppLoadingSpinner(
                message: 'Loading prescriptions...',
              );
            }

            final items = _buildItems(appointmentProvider.appointments);

            if (items.isEmpty) {
              return ListView(
                children: [
                  if (appointmentProvider.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: AppErrorBox(
                        message: appointmentProvider.errorMessage!,
                      ),
                    ),
                  const SizedBox(height: 80),
                  Center(
                    child: Text(
                      'No prescriptions yet.',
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
                ...items.map((item) {
                  return GestureDetector(
                    onTap: () {
                      AppRouter.goPrescription(context, item.appointmentId);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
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
                            item.prescription.diagnosis,
                            style: AppTextStyles.label,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${item.prescription.medications.length} medication(s)',
                            style: AppTextStyles.bodySmall,
                          ),
                          if (item.prescription.createdAt != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              formatShortDate(item.prescription.createdAt!),
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ],
                      ),
                    ),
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

class _PrescriptionItem {
  const _PrescriptionItem({
    required this.appointmentId,
    required this.prescription,
  });

  final String appointmentId;
  final PrescriptionModel prescription;
}
