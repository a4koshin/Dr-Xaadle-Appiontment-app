import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';

class ChatAvatar extends StatelessWidget {
  const ChatAvatar({
    super.key,
    required this.initials,
    this.size = 48,
    this.showOnline = true,
  });

  final String initials;
  final double size;
  final bool showOnline;

  @override
  Widget build(BuildContext context) {
    final dotSize = size * 0.22;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.navActive,
              shape: BoxShape.circle,
            ),
            child: Text(
              initials,
              style: AppTextStyles.label.copyWith(
                color: AppColors.textOnPrimary,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.32,
              ),
            ),
          ),
          if (showOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.surface,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String chatInitialsFromName(String name) {
  final cleaned = name.replaceAll(RegExp(r'^Dr\.?\s*', caseSensitive: false), '');
  final parts = cleaned.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) {
    return 'DX';
  }
  if (parts.length == 1) {
    return parts.first.length >= 2
        ? parts.first.substring(0, 2).toUpperCase()
        : parts.first.toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
