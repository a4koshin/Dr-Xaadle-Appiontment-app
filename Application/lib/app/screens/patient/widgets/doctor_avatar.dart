import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import '../../../state/doctor_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Local fallback image for doctor marketing/hero surfaces when no photo is uploaded.
const String kDefaultDoctorAvatarAsset = 'assets/images/dr_xaadle_avatar.jpeg';

String? doctorAvatarUrl(DoctorProvider provider) {
  final url = provider.doctorUser?.doctorProfile?.avatarUrl;
  if (url == null || url.isEmpty || url.contains('dicebear.com')) {
    return null;
  }
  return url;
}

/// True only for a real uploaded photo (not generated placeholders).
bool hasUploadedAvatar(String? url) {
  if (url == null || url.trim().isEmpty) {
    return false;
  }
  return !url.contains('dicebear.com');
}

/// Circular avatar: uploaded photo when set, otherwise initials.
class DoctorAvatar extends StatelessWidget {
  const DoctorAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.seed,
    this.size = 48,
    this.showOnline = false,
    this.backgroundColor = AppColors.navActive,
    this.borderRadius,
  });

  final String name;
  final String? imageUrl;
  /// Unused — kept so existing call sites that pass [seed] still compile.
  final String? seed;
  final double size;
  final bool showOnline;
  final Color backgroundColor;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final dotSize = size * 0.22;
    final photoUrl = hasUploadedAvatar(imageUrl) ? imageUrl!.trim() : null;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _AvatarImage(
            imageUrl: photoUrl,
            size: size,
            borderRadius: borderRadius,
            initials: doctorInitialsFromName(name),
            backgroundColor: backgroundColor,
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
                    width: 2.w,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AvatarImage extends StatelessWidget {
  const _AvatarImage({
    required this.size,
    required this.initials,
    required this.backgroundColor,
    this.imageUrl,
    this.borderRadius,
  });

  final String? imageUrl;
  final double size;
  final String initials;
  final Color backgroundColor;
  final BorderRadius? borderRadius;

  Widget _clip(Widget child) {
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return ClipOval(child: child);
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null) {
      return _clip(
        CachedNetworkImage(
          imageUrl: imageUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => _InitialsAvatar(
            size: size,
            initials: initials,
            backgroundColor: backgroundColor,
            borderRadius: borderRadius,
          ),
          errorWidget: (_, _, _) => _InitialsAvatar(
            size: size,
            initials: initials,
            backgroundColor: backgroundColor,
            borderRadius: borderRadius,
          ),
        ),
      );
    }

    return _InitialsAvatar(
      size: size,
      initials: initials,
      backgroundColor: backgroundColor,
      borderRadius: borderRadius,
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({
    required this.size,
    required this.initials,
    required this.backgroundColor,
    this.borderRadius,
  });

  final double size;
  final String initials;
  final Color backgroundColor;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: borderRadius ?? BorderRadius.circular(size / 2),
      ),
      child: Text(
        initials,
        style: AppTextStyles.label.copyWith(
          color: AppColors.textOnPrimary,
          fontSize: size * 0.32,
        ),
      ),
    );
  }
}

String doctorInitialsFromName(String name) {
  final cleaned =
      name.replaceAll(RegExp(r'^Dr\.?\s*', caseSensitive: false), '');
  final parts = cleaned.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) {
    return '?';
  }
  if (parts.length == 1) {
    return parts.first.length >= 2
        ? parts.first.substring(0, 2).toUpperCase()
        : parts.first.toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
