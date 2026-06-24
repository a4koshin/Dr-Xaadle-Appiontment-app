import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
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
            padding: const EdgeInsets.all(14),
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
          style: AppTextStyles.caption.copyWith(
            color: AppColors.heroMuted,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Book a video consultation with your doctor.',
          style: AppTextStyles.heading4.copyWith(
            color: AppColors.textOnSecondary,
            fontSize: 15,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 12),
        _HeroActionButton(
          label: 'Book video visit',
          icon: AppIconly.video,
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                AppIconly.video,
                color: AppColors.primary,
                size: 12,
              ),
              const SizedBox(width: 4),
              Text(
                'Upcoming · ${formatCountdownShort(countdownMs)}',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primaryLight,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primary,
              child: Text(
                doctorInitials,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textOnPrimary,
                  fontSize: 11,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctorName,
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textOnSecondary,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    visitTitle,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.heroMuted,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _ScheduleItem(
              icon: AppIconly.calendar,
              label: formatScheduleDayLabel(appointment.scheduledAt),
            ),
            const SizedBox(width: 16),
            _ScheduleItem(
              icon: AppIconly.time,
              label: formatHeroTime(appointment.scheduledAt),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _HeroActionButton(
          label: 'Join consultation',
          icon: AppIconly.video,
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
          size: 14,
          color: AppColors.textOnSecondary,
        ),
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

class _HeroActionButton extends StatelessWidget {
  const _HeroActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 40,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: AppTextStyles.button.copyWith(fontSize: 14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16),
            const SizedBox(width: 6),
            Text(label),
          ],
        ),
      ),
    );
  }
}
