import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
import '../../patient/patient_formatters.dart';
import '../../patient/widgets/appointment_status_badge.dart';

class DoctorAppointmentTile extends StatelessWidget {
  const DoctorAppointmentTile({
    super.key,
    required this.appointment,
    required this.onTap,
  });

  final AppointmentModel appointment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final patientName = appointment.patient?.fullName ?? 'Patient';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(patientName, style: AppTextStyles.label),
                  const SizedBox(height: 6),
                  Text(
                    formatAppointmentDateTime(appointment.scheduledAt),
                    style: AppTextStyles.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    appointment.symptoms,
                    style: AppTextStyles.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AppointmentStatusBadge(status: appointment.status),
          ],
        ),
      ),
    );
  }
}
