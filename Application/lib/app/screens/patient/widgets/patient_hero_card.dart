import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
import '../../../widgets/app_button.dart';
import '../patient_formatters.dart';

class PatientHeroCard extends StatelessWidget {
  const PatientHeroCard({
    super.key,
    this.upcomingAppointment,
    this.countdownMs,
    required this.doctorName,
    required this.doctorInitials,
    required this.onBookNow,
    this.onJoinConsultation,
  });

  final AppointmentModel? upcomingAppointment;
  final int? countdownMs;
  final String doctorName;
  final String doctorInitials;
  final VoidCallback onBookNow;
  final VoidCallback? onJoinConsultation;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -30,
            right: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: upcomingAppointment != null
                ? _UpcomingContent(
                    appointment: upcomingAppointment!,
                    countdownMs: countdownMs,
                    doctorName: doctorName,
                    doctorInitials: doctorInitials,
                    onJoinConsultation: onJoinConsultation,
                  )
                : _EmptyContent(onBookNow: onBookNow),
          ),
        ],
      ),
    );
  }
}

class _EmptyContent extends StatelessWidget {
  const _EmptyContent({required this.onBookNow});

  final VoidCallback onBookNow;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'No upcoming visit',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.heroMuted,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Book a video consultation with your doctor.',
          style: AppTextStyles.heading3.copyWith(
            color: AppColors.textOnSecondary,
            height: 1.3,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 20),
        AppButton(
          label: 'Book video visit',
          icon: AppIconly.videoBold,
          onPressed: onBookNow,
        ),
      ],
    );
  }
}

class _UpcomingContent extends StatelessWidget {
  const _UpcomingContent({
    required this.appointment,
    required this.doctorName,
    required this.doctorInitials,
    this.countdownMs,
    this.onJoinConsultation,
  });

  final AppointmentModel appointment;
  final String doctorName;
  final String doctorInitials;
  final int? countdownMs;
  final VoidCallback? onJoinConsultation;

  @override
  Widget build(BuildContext context) {
    final visitTitle = appointment.symptoms.trim().isNotEmpty
        ? appointment.symptoms.trim()
        : 'Follow-up consultation';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                AppIconly.video,
                color: AppColors.primary,
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                'Upcoming · ${formatCountdownShort(countdownMs)}',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primaryLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.primary,
              child: Text(
                doctorInitials,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textOnPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctorName,
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textOnSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    visitTitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.heroMuted,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _ScheduleItem(
              icon: AppIconly.calendar,
              label: formatScheduleDayLabel(appointment.scheduledAt),
            ),
            const SizedBox(width: 24),
            _ScheduleItem(
              icon: AppIconly.time,
              label: formatHeroTime(appointment.scheduledAt),
            ),
          ],
        ),
        const SizedBox(height: 18),
        AppButton(
          label: 'Join consultation',
          icon: AppIconly.videoBold,
          onPressed: onJoinConsultation,
        ),
      ],
    );
  }
}

class _ScheduleItem extends StatelessWidget {
  const _ScheduleItem({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: AppColors.textOnSecondary,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textOnSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
