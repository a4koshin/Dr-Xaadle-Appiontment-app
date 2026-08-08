import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

/// Typography scale for DR Xaadle (responsive Poppins weights).
abstract final class AppTextStyles {
  static TextStyle get _base => TextStyle(
        fontFamily: AppFonts.poppins,
        fontWeight: AppFonts.light,
        color: AppColors.textPrimary,
        height: 1.4,
        fontSize: 14.sp,
      );

  // Headings
  static TextStyle get heading1 => _base.copyWith(
        fontSize: 26.sp,
        fontWeight: AppFonts.semiBold,
        letterSpacing: -0.5,
      );

  static TextStyle get heading2 => _base.copyWith(
        fontSize: 22.sp,
        fontWeight: AppFonts.semiBold,
        letterSpacing: -0.3,
      );

  static TextStyle get heading3 => _base.copyWith(
        fontSize: 18.sp,
        fontWeight: AppFonts.medium,
      );

  static TextStyle get heading4 => _base.copyWith(
        fontSize: 16.sp,
        fontWeight: AppFonts.medium,
      );

  // Body
  static TextStyle get bodyLarge => _base.copyWith(
        fontSize: 15.sp,
        fontWeight: AppFonts.light,
      );

  static TextStyle get body => _base.copyWith(
        fontSize: 14.sp,
        fontWeight: AppFonts.light,
      );

  static TextStyle get bodySmall => _base.copyWith(
        fontSize: 13.sp,
        fontWeight: AppFonts.light,
        color: AppColors.textSecondary,
      );

  // Caption & labels
  static TextStyle get caption => _base.copyWith(
        fontSize: 11.sp,
        fontWeight: AppFonts.light,
        color: AppColors.textMuted,
      );

  static TextStyle get label => _base.copyWith(
        fontSize: 13.sp,
        fontWeight: AppFonts.medium,
      );

  static TextStyle get button => _base.copyWith(
        fontSize: 15.sp,
        fontWeight: AppFonts.medium,
        color: AppColors.textOnPrimary,
      );

  static TextStyle get overline => _base.copyWith(
        fontSize: 10.sp,
        fontWeight: AppFonts.medium,
        letterSpacing: 0.8,
        color: AppColors.textMuted,
      );
}
