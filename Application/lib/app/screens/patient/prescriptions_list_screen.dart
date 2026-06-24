import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/appointment_model.dart';
import '../../models/prescription_model.dart';
import '../../state/appointment_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'patient_formatters.dart';
import 'widgets/patient_recent_prescriptions_table.dart';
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
      final aDate = a.prescription.createdAt ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.prescription.createdAt ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    return items;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceVariant,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _MyMedicinesHeader(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () {
                  return context.read<AppointmentProvider>().loadMyAppointments();
                },
                child: Consumer<AppointmentProvider>(
                  builder: (context, appointmentProvider, child) {
                    if (appointmentProvider.isLoading &&
                        appointmentProvider.appointments.isEmpty) {
                      return ListView(
                        children: [
                          const SizedBox(height: 120),
                          const AppLoadingSpinner(
                            message: 'Loading medicines...',
                          ),
                        ],
                      );
                    }

                    final items =
                        _buildItems(appointmentProvider.appointments);

                    if (items.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        children: [
                          if (appointmentProvider.errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: AppErrorBox(
                                message: appointmentProvider.errorMessage!,
                              ),
                            ),
                          const SizedBox(height: 80),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              'No prescriptions yet.',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      );
                    }

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        if (appointmentProvider.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: AppErrorBox(
                              message: appointmentProvider.errorMessage!,
                            ),
                          ),
                        ...items.map((item) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 24),
                            child: _PrescriptionSection(
                              item: item,
                              onTap: () {
                                AppRouter.goPrescription(
                                  context,
                                  item.appointmentId,
                                );
                              },
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MyMedicinesHeader extends StatelessWidget {
  const _MyMedicinesHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(12),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    AppIconly.arrowBack,
                    color: AppColors.secondary,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          Text(
            'My medicines',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrescriptionSection extends StatelessWidget {
  const _PrescriptionSection({
    required this.item,
    required this.onTap,
  });

  final _PrescriptionItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final prescription = item.prescription;
    final dateLabel = prescription.createdAt != null
        ? formatShortDate(prescription.createdAt!)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                prescription.diagnosis,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
            if (dateLabel != null)
              Text(
                dateLabel,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          formatPrescriptionDisplayId(prescription.id),
          style: AppTextStyles.caption.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
            fontFamily: 'monospace',
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 10),
        PatientRecentPrescriptionsTable(
          prescription: prescription,
          onTap: onTap,
        ),
      ],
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
