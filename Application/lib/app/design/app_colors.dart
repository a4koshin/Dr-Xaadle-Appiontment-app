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
  static const Color surfaceVariant = Color(0xFFFFFFFF);
  static const Color fieldFill = Color(0xFFF4F6F9);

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

  // Quick action accents (patient home)
  static const Color actionPrescription = Color(0xFF7C3AED);
  static const Color actionPrescriptionLight = Color(0xFFF3E8FF);
  static const Color actionPayment = Color(0xFFF97316);
  static const Color actionPaymentLight = Color(0xFFFFF7ED);
  static const Color heroBadge = Color(0x33FFFFFF);
  static const Color heroMuted = Color(0xFFB8C4D9);
  static const Color heroUpcomingBadgeBg = Color(0xFF1A302B);
  static const Color heroUpcomingBadgeText = Color(0xFF7ED0A8);
  static const Color heroDecorative = Color(0xFF0C2347);
  static const Color slotChipBg = Color(0xFFE6F7F0);
  static const Color navActive = Color(0xFF61B390);
  static const Color navInactive = Color(0xFFA0AABF);
}
