import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design/app_fonts.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/appointment_model.dart';
import '../../../models/enums/appointment_status.dart';
import '../../../models/enums/payment_status.dart';
import '../../patient/patient_formatters.dart';
import '../../patient/widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DoctorUpNextCard extends StatefulWidget {
  const DoctorUpNextCard({
    super.key,
    required this.appointment,
    required this.onChart,
    this.onStart,
  });

  final AppointmentModel appointment;
  final VoidCallback onChart;
  final VoidCallback? onStart;

  @override
  State<DoctorUpNextCard> createState() => _DoctorUpNextCardState();
}

class _DoctorUpNextCardState extends State<DoctorUpNextCard> {
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _startCountdownTimer();
  }

  @override
  void didUpdateWidget(covariant DoctorUpNextCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appointment.id != widget.appointment.id ||
        !oldWidget.appointment.scheduledAt
            .isAtSameMomentAs(widget.appointment.scheduledAt)) {
      _startCountdownTimer();
    }
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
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

  String get _patientName => widget.appointment.patient?.fullName ?? 'Patient';

  String get _visitLabel {
    final age = widget.appointment.patient?.age;
    final reason = widget.appointment.symptoms.trim().isNotEmpty
        ? widget.appointment.symptoms.trim()
        : 'Consultation';
    if (age != null) {
      return 'Age $age · $reason';
    }
    return reason;
  }

  bool get _isPaid =>
      widget.appointment.payment?.status == PaymentStatus.success;

  bool get _isWaiting =>
      widget.appointment.status == AppointmentStatus.pending;

  @override
  Widget build(BuildContext context) {
    final countdownMs = countdownMsForAppointment(widget.appointment);

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -28.h,
            right: -20.w,
            child: Container(
              width: 110.w,
              height: 110.h,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            bottom: -36.h,
            left: -16.w,
            child: Container(
              width: 90.w,
              height: 90.h,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(18.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppIconly.time,
                            color: AppColors.heroUpcomingBadgeText,
                            size: 13.sp,
                          ),
                          SizedBox(width: 5.w),
                          Text(
                            'Starts ${formatCountdownShort(countdownMs)}',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.heroUpcomingBadgeText,
                              fontSize: 12.sp,
                              fontWeight: AppFonts.medium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        _isWaiting ? 'Waiting' : 'Confirmed',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textOnSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(3.r),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                          width: 2,
                        ),
                      ),
                      child: DoctorAvatar(
                        name: _patientName,
                        seed: widget.appointment.patientId,
                        imageUrl: widget.appointment.patient?.avatarUrl,
                        size: 48.sp,
                        backgroundColor: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _patientName,
                            style: AppTextStyles.heading4.copyWith(
                              color: AppColors.textOnSecondary,
                              fontSize: 17.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            _visitLabel,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.heroMuted,
                              fontSize: 13.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    _InfoItem(
                      icon: AppIconly.time,
                      label: formatHeroTime(widget.appointment.scheduledAt),
                    ),
                    SizedBox(width: 18.w),
                    const _InfoItem(icon: AppIconly.video, label: 'Video'),
                    SizedBox(width: 18.w),
                    _InfoItem(
                      icon: AppIconly.wallet,
                      label: _isPaid ? 'Paid' : 'Unpaid',
                    ),
                  ],
                ),
                SizedBox(height: 18.h),
                Row(
                  children: [
                    Expanded(
                      child: _HeroButton(
                        label: 'Chart',
                        icon: AppIconly.records,
                        onPressed: widget.onChart,
                        filled: false,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _HeroButton(
                        label: 'Start',
                        icon: AppIconly.videoBold,
                        onPressed: widget.onStart,
                        filled: true,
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

class DoctorClearScheduleCard extends StatelessWidget {
  const DoctorClearScheduleCard({
    super.key,
    required this.onManageSchedule,
  });

  final VoidCallback onManageSchedule;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18.w, 20.h, 18.w, 18.h),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Icon(
              AppIconly.calendar,
              color: AppColors.primary,
              size: 22.sp,
            ),
          ),
          SizedBox(height: 14.h),
          Text(
            'Your schedule is clear',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontSize: 17.sp,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'No upcoming visits right now. Keep your availability open so patients can book.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 13.sp,
              height: 1.45,
            ),
          ),
          SizedBox(height: 14.h),
          SizedBox(
            width: double.infinity,
            height: 44.h,
            child: ElevatedButton(
              onPressed: onManageSchedule,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textOnPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
                textStyle: AppTextStyles.button.copyWith(fontSize: 14.sp),
              ),
              child: const Text('Manage schedule'),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15.sp, color: AppColors.textOnSecondary),
        SizedBox(width: 6.w),
        Text(
          label,
          style: AppTextStyles.label.copyWith(
            color: AppColors.textOnSecondary,
            fontSize: 13.sp,
          ),
        ),
      ],
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.label,
    required this.icon,
    required this.filled,
    this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48.h,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: filled
              ? AppColors.primary
              : Colors.white.withValues(alpha: 0.1),
          foregroundColor: AppColors.textOnSecondary,
          disabledBackgroundColor: filled
              ? AppColors.primary.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.06),
          disabledForegroundColor:
              AppColors.textOnPrimary.withValues(alpha: 0.7),
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
          textStyle: AppTextStyles.button.copyWith(fontSize: 14.sp),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17.sp),
            SizedBox(width: 8.w),
            Text(label),
          ],
        ),
      ),
    );
  }
}
