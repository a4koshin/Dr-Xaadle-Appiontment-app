import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
import '../../../models/enums/appointment_status.dart';
import '../../../models/enums/payment_status.dart';
import '../patient_formatters.dart';

class AppointmentTile extends StatelessWidget {
  const AppointmentTile({
    super.key,
    required this.appointment,
    required this.doctorName,
    required this.isUpcoming,
    required this.onTap,
    this.onJoin,
  });

  final AppointmentModel appointment;
  final String doctorName;
  final bool isUpcoming;
  final VoidCallback onTap;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final visitTitle = appointment.symptoms.trim().isNotEmpty
        ? appointment.symptoms.trim()
        : 'General consultation';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _VideoIconBox(isUpcoming: isUpcoming),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visitTitle,
                        style: AppTextStyles.label.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$doctorName · Video consultation',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusPill(
                  appointment: appointment,
                  isUpcoming: isUpcoming,
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: AppColors.border),
            ),
            Row(
              children: [
                Icon(
                  AppIconly.calendar,
                  size: 15,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  isUpcoming
                      ? formatScheduleDayLabel(appointment.scheduledAt)
                      : formatVisitDate(appointment.scheduledAt),
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  AppIconly.time,
                  size: 15,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  formatHeroTime(appointment.scheduledAt),
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (isUpcoming && onJoin != null && _canJoin(appointment))
                  _JoinButton(onPressed: onJoin!),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static bool _canJoin(AppointmentModel appointment) {
    if (appointment.status != AppointmentStatus.approved) {
      return false;
    }

    final payment = appointment.payment;
    if (payment == null || payment.status != PaymentStatus.success) {
      return false;
    }

    final diff = appointment.scheduledAt.difference(DateTime.now()).inMinutes;
    return diff <= 15 && diff >= -60;
  }
}

class _VideoIconBox extends StatelessWidget {
  const _VideoIconBox({required this.isUpcoming});

  final bool isUpcoming;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: isUpcoming
            ? AppColors.primaryLight
            : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        AppIconly.video,
        size: 22,
        color: isUpcoming ? AppColors.primary : AppColors.secondary,
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.appointment,
    required this.isUpcoming,
  });

  final AppointmentModel appointment;
  final bool isUpcoming;

  @override
  Widget build(BuildContext context) {
    if (isUpcoming) {
      final countdownMs =
          appointment.scheduledAt.difference(DateTime.now()).inMilliseconds;
      final label = formatCountdownShort(
        countdownMs > 0 ? countdownMs : 0,
      );

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_rounded,
            size: 14,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 4),
          Text(
            _pastLabel(appointment.status),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  static String _pastLabel(AppointmentStatus status) {
    if (status == AppointmentStatus.completed) return 'Done';
    if (status == AppointmentStatus.cancelled) return 'Cancelled';
    if (status == AppointmentStatus.declined) return 'Declined';
    return 'Done';
  }
}

class _JoinButton extends StatelessWidget {
  const _JoinButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                AppIconly.videoBold,
                size: 16,
                color: AppColors.textOnPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                'Join',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.textOnPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
