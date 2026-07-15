import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import '../../../models/enums/appointment_status.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AppointmentStatusBadge extends StatelessWidget {
  const AppointmentStatusBadge({
    super.key,
    required this.status,
  });

  final AppointmentStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        _label,
        style: AppTextStyles.caption.copyWith(
          color: _textColor,
        ),
      ),
    );
  }

  String get _label {
    if (status == AppointmentStatus.pending) return 'Pending';
    if (status == AppointmentStatus.approved) return 'Approved';
    if (status == AppointmentStatus.declined) return 'Declined';
    if (status == AppointmentStatus.completed) return 'Completed';
    return 'Cancelled';
  }

  Color get _backgroundColor {
    if (status == AppointmentStatus.pending) return AppColors.warningLight;
    if (status == AppointmentStatus.approved) return AppColors.infoLight;
    if (status == AppointmentStatus.declined) return AppColors.errorLight;
    if (status == AppointmentStatus.completed) return AppColors.successLight;
    return AppColors.fieldFill;
  }

  Color get _textColor {
    if (status == AppointmentStatus.pending) return AppColors.warning;
    if (status == AppointmentStatus.approved) return AppColors.info;
    if (status == AppointmentStatus.declined) return AppColors.error;
    if (status == AppointmentStatus.completed) return AppColors.success;
    return AppColors.textMuted;
  }
}
