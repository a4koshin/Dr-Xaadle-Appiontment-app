import 'package:flutter/material.dart';

/// Central color palette for DR Xaadle.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF3FB489);
  static const Color primaryDark = Color(0xFF2E9A73);
  static const Color primaryLight = Color(0xFFE6F7F0);
  static const Color secondary = Color(0xFF061A40);

  // Backgrounds
  static const Color background = Color(0xFFFFFFFF);
  static const Color scaffoldBackground = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF4F6F9);

  // Text
  static const Color textPrimary = Color(0xFF061A40);
  static const Color textSecondary = Color(0xFF4B5D78);
  static const Color textMuted = Color(0xFF9AA4B2);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnSecondary = Color(0xFFFFFFFF);

  // Borders & dividers
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFE5E7EB);

  // Semantic
  static const Color success = Color(0xFF3FB489);
  static const Color successLight = Color(0xFFE6F7F0);
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF061A40);
  static const Color infoLight = Color(0xFFE8EDF5);

  // Appointment status badges
  static const Color statusPending = Color(0xFFD97706);
  static const Color statusApproved = Color(0xFF061A40);
  static const Color statusCompleted = Color(0xFF3FB489);
  static const Color statusDeclined = Color(0xFFDC2626);
  static const Color statusCancelled = Color(0xFF6B7280);

  // Misc
  static const Color shimmerBase = Color(0xFFE2E8F0);
  static const Color shimmerHighlight = Color(0xFFF8FAFC);
  static const Color shadow = Color(0x1A061A40);
  static const Color overlay = Color(0x80061A40);
}
