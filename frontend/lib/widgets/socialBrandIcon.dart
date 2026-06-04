import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Brand icon sized for social login buttons (24×24, rounded).
class SocialBrandIcon extends StatelessWidget {
  final String asset;

  /// Standard touch-friendly brand size inside 52px-tall buttons.
  static const double size = 24;

  const SocialBrandIcon({super.key, required this.asset});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.2),
        child: SvgPicture.asset(
          asset,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
