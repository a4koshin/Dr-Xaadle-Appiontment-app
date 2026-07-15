import 'package:flutter/material.dart';

import '../../../design/app_fonts.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_iconly_icons.dart';
import '../../../design/app_text_styles.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PatientProfileMenuTile extends StatelessWidget {
  const PatientProfileMenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.showDivider = true,
    this.fullWidthDivider = false,
    this.minimal = false,
    this.showChevron = true,
    this.iconBackgroundColor = AppColors.primaryLight,
    this.iconColor = AppColors.primary,
    this.titleColor = AppColors.secondary,
    this.isLoading = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool showDivider;
  final bool fullWidthDivider;
  final bool minimal;
  final bool showChevron;
  final Color iconBackgroundColor;
  final Color iconColor;
  final Color titleColor;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = fullWidthDivider ? 20.w : 16.w;
    final iconSize = minimal ? 20.sp : 40.w;
    final iconGap = minimal ? 16.w : 14.w;
    final dividerIndent =
        fullWidthDivider ? 0.0 : horizontalPadding + iconSize + iconGap;

    return Column(
      children: [
        InkWell(
          onTap: isLoading ? null : onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: minimal ? 14.h : 12.h,
            ),
            child: Row(
              children: [
                if (minimal)
                  Icon(
                    icon,
                    color: AppColors.textSecondary,
                    size: 20.sp,
                  )
                else
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: iconBackgroundColor,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      icon,
                      color: iconColor,
                      size: 20.sp,
                    ),
                  ),
                SizedBox(width: iconGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.body.copyWith(
                          color: titleColor,
                          fontSize: 15.sp,
                          fontWeight: AppFonts.light,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        SizedBox(height: 2.h),
                        Text(
                          subtitle!,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isLoading)
                  SizedBox(
                    width: 18.w,
                    height: 18.w,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.error,
                    ),
                  )
                else if (showChevron)
                  Icon(
                    AppIconly.chevronRight,
                    color: AppColors.textMuted,
                    size: minimal ? 16.sp : 18.sp,
                  ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1.h,
            thickness: 1,
            indent: dividerIndent,
            endIndent: fullWidthDivider ? 0 : 16.w,
            color: AppColors.border,
          ),
      ],
    );
  }
}

class PatientProfileMenuCard extends StatelessWidget {
  const PatientProfileMenuCard({
    super.key,
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: children,
      ),
    );
  }
}
