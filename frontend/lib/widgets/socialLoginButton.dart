import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../app/theme/appColors.dart';
import 'socialBrandIcon.dart';

class SocialLoginButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String iconAsset;
  final String label;

  const SocialLoginButton({
    super.key,
    required this.onPressed,
    required this.iconAsset,
    required this.label,
  });

  static const double _height = 52;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: _height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          children: [
            SocialBrandIcon(asset: iconAsset),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.dark,
                  height: 1.25,
                ),
              ),
            ),
            const SizedBox(width: SocialBrandIcon.size),
          ],
        ),
      ),
    );
  }
}
