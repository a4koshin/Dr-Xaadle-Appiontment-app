import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../app/theme/appColors.dart';

/// Docked bottom bar — full width, rounded top corners, icon + label tabs.
class GlassBottomNavShell extends StatelessWidget {
  final Widget child;
  final double shellHeight;
  final Widget? overlay;

  static const double barHeight = 64;
  static const double fabShellHeight = 80;

  const GlassBottomNavShell({
    super.key,
    required this.child,
    this.shellHeight = barHeight,
    this.overlay,
  });

  static double scrollBottomClearance(
    BuildContext context, {
    double shellHeight = barHeight,
  }) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return shellHeight + bottomInset + 16;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final totalBarHeight = barHeight + bottomInset;

    if (overlay != null) {
      return SizedBox(
        height: shellHeight + bottomInset,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            _bar(totalBarHeight: totalBarHeight, bottomInset: bottomInset),
            overlay!,
          ],
        ),
      );
    }

    return _bar(totalBarHeight: totalBarHeight, bottomInset: bottomInset);
  }

  Widget _bar({required double totalBarHeight, required double bottomInset}) {
    return Container(
      height: totalBarHeight,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.dark.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: child,
    );
  }
}

Widget dockNavItem({
  required bool active,
  required IconData outIcon,
  required IconData inIcon,
  required String label,
  required VoidCallback onTap,
  Widget? icon,
}) {
  final color =
      active ? AppColors.primary : AppColors.dark.withValues(alpha: 0.55);

  return Expanded(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon ??
              Icon(active ? inIcon : outIcon, size: 22, color: color),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: color,
              height: 1.0,
            ),
          ),
        ],
      ),
    ),
  );
}
