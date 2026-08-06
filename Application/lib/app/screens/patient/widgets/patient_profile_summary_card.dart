import 'package:flutter/material.dart';

import '../../../design/app_fonts.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import 'doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ProfileSummaryStat {
  const ProfileSummaryStat({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;
}

class PatientProfileSummaryCard extends StatelessWidget {
  const PatientProfileSummaryCard({
    super.key,
    required this.fullName,
    required this.metaLine,
    required this.patientDisplayId,
    this.avatarUrl,
    this.avatarSeed,
    this.bloodType,
    this.weightLabel,
    this.allergy,
    this.stats,
    this.onEditTap,
    this.onAvatarTap,
    this.isUploadingAvatar = false,
  });

  final String fullName;
  final String metaLine;
  final String patientDisplayId;
  final String? avatarUrl;
  final String? avatarSeed;
  final String? bloodType;
  final String? weightLabel;
  final String? allergy;
  final List<ProfileSummaryStat>? stats;
  final VoidCallback? onEditTap;
  final VoidCallback? onAvatarTap;
  final bool isUploadingAvatar;

  List<ProfileSummaryStat> get _resolvedStats {
    if (stats != null && stats!.isNotEmpty) {
      return stats!;
    }
    return [
      ProfileSummaryStat(
        value: bloodType?.isNotEmpty == true ? bloodType! : '—',
        label: 'Blood type',
      ),
      ProfileSummaryStat(
        value: weightLabel?.isNotEmpty == true ? weightLabel! : '—',
        label: 'Weight',
      ),
      ProfileSummaryStat(
        value: allergy?.isNotEmpty == true ? allergy! : '—',
        label: 'Allergy',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Avatar(
              fullName: fullName,
              avatarUrl: avatarUrl,
              onTap: onAvatarTap,
              isUploading: isUploadingAvatar,
            ),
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
        _StatsRow(stats: _resolvedStats),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.fullName,
    this.avatarUrl,
    this.onTap,
    this.isUploading = false,
  });

  final String fullName;
  final String? avatarUrl;
  final VoidCallback? onTap;
  final bool isUploading;

  @override
  Widget build(BuildContext context) {
    final avatar = DoctorAvatar(
      name: fullName,
      imageUrl: avatarUrl,
      size: 56.sp,
      backgroundColor: AppColors.primary,
    );

    if (onTap == null && !isUploading) {
      return avatar;
    }

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            bottom: -2,
            right: -2,
            child: Container(
              width: 22.w,
              height: 22.w,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.background, width: 2),
              ),
              child: isUploading
                  ? Padding(
                      padding: EdgeInsets.all(4.r),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textOnPrimary,
                      ),
                    )
                  : Icon(
                      Icons.camera_alt_rounded,
                      size: 11.sp,
                      color: AppColors.textOnPrimary,
                    ),
            ),
          ),
        ],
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
  const _StatsRow({required this.stats});

  final List<ProfileSummaryStat> stats;

  @override
  Widget build(BuildContext context) {
    final columns = <Widget>[];
    for (var i = 0; i < stats.length; i++) {
      if (i > 0) {
        columns.add(const _VerticalRule());
      }
      columns.add(
        Expanded(
          child: _StatColumn(
            value: stats[i].value,
            label: stats[i].label,
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      padding: EdgeInsets.symmetric(vertical: 16.h),
      child: IntrinsicHeight(
        child: Row(children: columns),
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
