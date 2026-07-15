import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
import '../../patient/patient_formatters.dart';
import '../../patient/widgets/doctor_avatar.dart';

class DoctorAppointmentTile extends StatelessWidget {
  const DoctorAppointmentTile({
    super.key,
    required this.appointment,
    required this.onTap,
    this.onJoin,
  });

  final AppointmentModel appointment;
  final VoidCallback onTap;
  final VoidCallback? onJoin;

  String get _patientName => appointment.patient?.fullName ?? 'Patient';

  String get _visitLabel {
    final age = appointment.patient?.age;
    final reason = appointment.symptoms.trim().isNotEmpty
        ? appointment.symptoms.trim()
        : 'Consultation';
    if (age != null) {
      return 'Age $age · $reason';
    }
    return reason;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              DoctorAvatar(name: _patientName, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _patientName,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.secondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _visitLabel,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatHeroTime(appointment.scheduledAt),
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.secondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Material(
                    color: AppColors.primaryLight,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: onJoin ?? onTap,
                      customBorder: const CircleBorder(),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          AppIconly.videoBold,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
