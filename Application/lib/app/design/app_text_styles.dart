import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

/// Typography scale for DR Xaadle (light Poppins weights).
abstract final class AppTextStyles {
  static const TextStyle _base = TextStyle(
    fontFamily: AppFonts.poppins,
    fontWeight: AppFonts.light,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  // Headings
  static TextStyle get heading1 => _base.copyWith(
        fontSize: 28,
        fontWeight: AppFonts.semiBold,
        letterSpacing: -0.5,
      );

  static TextStyle get heading2 => _base.copyWith(
        fontSize: 24,
        fontWeight: AppFonts.semiBold,
        letterSpacing: -0.3,
      );

  static TextStyle get heading3 => _base.copyWith(
        fontSize: 20,
        fontWeight: AppFonts.medium,
      );

  static TextStyle get heading4 => _base.copyWith(
        fontSize: 18,
        fontWeight: AppFonts.medium,
      );

  // Body
  static TextStyle get bodyLarge => _base.copyWith(
        fontSize: 16,
        fontWeight: AppFonts.light,
      );

  static TextStyle get body => _base.copyWith(
        fontSize: 15,
        fontWeight: AppFonts.light,
      );

  static TextStyle get bodySmall => _base.copyWith(
        fontSize: 14,
        fontWeight: AppFonts.light,
        color: AppColors.textSecondary,
      );

  // Caption & labels
  static TextStyle get caption => _base.copyWith(
        fontSize: 12,
        fontWeight: AppFonts.light,
        color: AppColors.textMuted,
      );

  static TextStyle get label => _base.copyWith(
        fontSize: 14,
        fontWeight: AppFonts.medium,
      );

  static TextStyle get button => _base.copyWith(
        fontSize: 16,
        fontWeight: AppFonts.medium,
        color: AppColors.textOnPrimary,
      );

  static TextStyle get overline => _base.copyWith(
        fontSize: 11,
        fontWeight: AppFonts.medium,
        letterSpacing: 0.8,
        color: AppColors.textMuted,
      );
}
