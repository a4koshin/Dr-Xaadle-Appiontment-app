import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../app/theme/appColors.dart';

/// Floating pill bar with glass blur.
class GlassBottomNavShell extends StatelessWidget {
  final Widget child;
  final double barHeight;

  const GlassBottomNavShell({
    super.key,
    required this.child,
    this.barHeight = 72,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 8 + bottomInset),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              height: barHeight,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: AppColors.white.withValues(alpha: 0.75),
                border: Border.all(
                  color: AppColors.white.withValues(alpha: 0.9),
                  width: 1,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

Widget glassNavTab({
  required bool active,
  required IconData outIcon,
  required IconData inIcon,
  required String label,
  required VoidCallback onTap,
  Widget? icon,
}) {
  return Expanded(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: icon ??
                  Icon(
                    active ? inIcon : outIcon,
                    color: active ? AppColors.primary : AppColors.textHint,
                    size: 22,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: active ? AppColors.primary : AppColors.textHint,
                height: 1.0,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Call tab — slightly larger icon with green background.
Widget glassNavCallTab({required VoidCallback onTap}) {
  return Expanded(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.videocam_rounded,
                color: AppColors.white,
                size: 26,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Call',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
                height: 1.0,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
