import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
import '../../../../l10n/app_localizations.dart';
import '../patient_formatters.dart';
import 'doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PatientHeroCard extends StatefulWidget {
  const PatientHeroCard({
    super.key,
    required this.appointment,
    required this.doctorName,
    required this.doctorInitials,
    this.doctorAvatarUrl,
    this.onJoinConsultation,
  });

  final AppointmentModel appointment;
  final String doctorName;
  final String doctorInitials;
  final String? doctorAvatarUrl;
  final VoidCallback? onJoinConsultation;

  @override
  State<PatientHeroCard> createState() => _PatientHeroCardState();
}

class _PatientHeroCardState extends State<PatientHeroCard> {
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _startCountdownTimer();
  }

  @override
  void didUpdateWidget(covariant PatientHeroCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appointment.id != widget.appointment.id ||
        !oldWidget.appointment.scheduledAt
            .isAtSameMomentAs(widget.appointment.scheduledAt)) {
      _startCountdownTimer();
    }
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    // Refresh countdown label; parent BannerExpiryScheduler handles hide/switch.
    _countdownTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -24,
            right: -24,
            child: Container(
              width: 80.w,
              height: 80.h,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(14.w),
            child: _UpcomingContent(
              appointment: widget.appointment,
              doctorName: widget.doctorName,
              doctorInitials: widget.doctorInitials,
              doctorAvatarUrl: widget.doctorAvatarUrl,
              onJoinConsultation: widget.onJoinConsultation,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingContent extends StatelessWidget {
  const _UpcomingContent({
    required this.appointment,
    required this.doctorName,
    required this.doctorInitials,
    this.doctorAvatarUrl,
    this.onJoinConsultation,
  });

  final AppointmentModel appointment;
  final String doctorName;
  final String doctorInitials;
  final String? doctorAvatarUrl;
  final VoidCallback? onJoinConsultation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final visitTitle = appointment.symptoms.trim().isNotEmpty
        ? appointment.symptoms.trim()
        : l10n.followUpConsultation;
    final countdownMs = countdownMsForAppointment(appointment);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                AppIconly.video,
                color: AppColors.primary,
                size: 12.sp,
              ),
              SizedBox(width: 4.w),
              Text(
                l10n.upcomingCountdown(formatCountdownShort(countdownMs)),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primaryLight,
                  fontSize: 11.sp,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            DoctorAvatar(
              name: doctorName,
              imageUrl: doctorAvatarUrl,
              size: 32.sp,
              backgroundColor: AppColors.primary,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctorName,
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textOnSecondary,
                      fontSize: 14.sp,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    visitTitle,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.heroMuted,
                      fontSize: 11.sp,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            _ScheduleItem(
              icon: AppIconly.calendar,
              label: formatAppointmentBookedDay(appointment.scheduledAt),
            ),
            SizedBox(width: 16.w),
            _ScheduleItem(
              icon: AppIconly.time,
              label: formatAppointmentBookedTime(appointment.scheduledAt),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        _HeroActionButton(
          label: l10n.joinVideoCall,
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
          size: 14.sp,
          color: AppColors.textOnSecondary,
        ),
        SizedBox(width: 4.w),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textOnSecondary,
            fontSize: 11.sp,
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
      height: 40.h,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10.r),
          ),
          textStyle: AppTextStyles.button.copyWith(fontSize: 14.sp),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16.sp),
            SizedBox(width: 6.w),
            Text(label),
          ],
        ),
      ),
    );
  }
}
