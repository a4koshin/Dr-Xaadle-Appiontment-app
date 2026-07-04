import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
import '../../../models/enums/appointment_status.dart';
import '../../../models/enums/payment_status.dart';
import '../../patient/patient_formatters.dart';
import '../../patient/widgets/doctor_avatar.dart';

class DoctorUpNextCard extends StatelessWidget {
  const DoctorUpNextCard({
    super.key,
    required this.appointment,
    required this.onChart,
    this.onStart,
  });

  final AppointmentModel appointment;
  final VoidCallback onChart;
  final VoidCallback? onStart;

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

  bool get _isPaid => appointment.payment?.status == PaymentStatus.success;

  String get _statusLabel {
    return appointment.status == AppointmentStatus.pending
        ? 'Waiting'
        : 'Confirmed';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -24,
            right: -24,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DoctorAvatar(
                      name: _patientName,
                      imageUrl: null,
                      size: 44,
                      backgroundColor: AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _patientName,
                            style: AppTextStyles.label.copyWith(
                              color: AppColors.textOnSecondary,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _visitLabel,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.heroMuted,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _statusLabel,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primaryLight,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _InfoChip(
                      icon: AppIconly.time,
                      label: formatHeroTime(appointment.scheduledAt),
                    ),
                    const SizedBox(width: 16),
                    const _InfoChip(icon: AppIconly.videoBold, label: 'Video'),
                    const SizedBox(width: 16),
                    _InfoChip(
                      icon: AppIconly.wallet,
                      label: _isPaid ? 'Paid' : 'Unpaid',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onChart,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          foregroundColor: AppColors.textOnSecondary,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(AppIconly.records, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              'Chart',
                              style: AppTextStyles.button.copyWith(
                                color: AppColors.textOnSecondary,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onStart,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textOnPrimary,
                          disabledBackgroundColor:
                              AppColors.primary.withValues(alpha: 0.35),
                          elevation: 0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(AppIconly.videoBold, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              'Start',
                              style: AppTextStyles.button.copyWith(
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textOnSecondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textOnSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
