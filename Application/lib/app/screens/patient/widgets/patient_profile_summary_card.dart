import 'package:flutter/material.dart';

import '../../../design/app_fonts.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import '../../../widgets/app_network_image.dart';
import '../patient_formatters.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PatientProfileSummaryCard extends StatelessWidget {
  const PatientProfileSummaryCard({
    super.key,
    required this.fullName,
    required this.metaLine,
    required this.patientDisplayId,
    this.avatarUrl,
    this.bloodType,
    this.weightLabel,
    this.allergy,
    this.onEditTap,
  });

  final String fullName;
  final String metaLine;
  final String patientDisplayId;
  final String? avatarUrl;
  final String? bloodType;
  final String? weightLabel;
  final String? allergy;
  final VoidCallback? onEditTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Avatar(fullName: fullName, avatarUrl: avatarUrl),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          fullName,
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: AppColors.secondary,
                            fontSize: 17.sp,
                            fontWeight: AppFonts.light,
                          ),
                        ),
                      ),
                      if (onEditTap != null) ...[
                        SizedBox(width: 8.w),
                        _EditButton(onTap: onEditTap!),
                      ],
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    metaLine,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 13.sp,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    'ID $patientDisplayId',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 13.sp,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 20.h),
        _StatsRow(
          bloodType: bloodType?.isNotEmpty == true ? bloodType! : '—',
          weight: weightLabel?.isNotEmpty == true ? weightLabel! : '—',
          allergy: allergy?.isNotEmpty == true ? allergy! : '—',
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.fullName, this.avatarUrl});

  final String fullName;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(28.r),
        child: AppNetworkImage(
          imageUrl: avatarUrl!,
          width: 56.w,
          height: 56.h,
          fit: BoxFit.cover,
        ),
      );
    }

    return CircleAvatar(
      radius: 28,
      backgroundColor: AppColors.primary,
      child: Text(
        initialsFromName(fullName),
        style: AppTextStyles.label.copyWith(
          color: AppColors.textOnPrimary,
          fontSize: 16.sp,
          fontWeight: AppFonts.light,
        ),
      ),
    );
  }
}

class _EditButton extends StatelessWidget {
  const _EditButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.fieldFill,
      borderRadius: BorderRadius.circular(10.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: SizedBox(
          width: 34.w,
          height: 34.h,
          child: Icon(
            AppIconly.edit,
            size: 16.sp,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.bloodType,
    required this.weight,
    required this.allergy,
  });

  final String bloodType;
  final String weight;
  final String allergy;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      padding: EdgeInsets.symmetric(vertical: 16.h),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _StatColumn(value: bloodType, label: 'Blood type'),
            ),
            const _VerticalRule(),
            Expanded(
              child: _StatColumn(value: weight, label: 'Weight'),
            ),
            const _VerticalRule(),
            Expanded(
              child: _StatColumn(value: allergy, label: 'Allergy'),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerticalRule extends StatelessWidget {
  const _VerticalRule();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.w,
      color: AppColors.border,
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              color: AppColors.secondary,
              fontSize: 15.sp,
              fontWeight: AppFonts.light,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textMuted,
              fontSize: 12.sp,
            ),
          ),
        ],
      ),
    );
  }
}
