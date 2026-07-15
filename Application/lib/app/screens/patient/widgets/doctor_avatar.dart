import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import '../../../state/doctor_provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Default local photo when the doctor has no uploaded avatar yet.
const String kDefaultDoctorAvatarAsset = 'assets/images/dr_xaadle_avatar.jpeg';

String? doctorAvatarUrl(DoctorProvider provider) {
  final url = provider.doctorUser?.doctorProfile?.avatarUrl;
  if (url == null || url.isEmpty) {
    return null;
  }
  return url;
}

/// Circular doctor avatar with network photo or local default image.
class DoctorAvatar extends StatelessWidget {
  const DoctorAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 48,
    this.showOnline = false,
    this.backgroundColor = AppColors.navActive,
    this.borderRadius,
  });

  final String name;
  final String? imageUrl;
  final double size;
  final bool showOnline;
  final Color backgroundColor;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final dotSize = size * 0.22;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _AvatarImage(
            imageUrl: imageUrl,
            size: size,
            borderRadius: borderRadius,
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
    required this.imageUrl,
    required this.size,
    this.borderRadius,
  });

  final String? imageUrl;
  final double size;
  final BorderRadius? borderRadius;

  Widget _clip(Widget child) {
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return ClipOval(child: child);
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return _clip(
        CachedNetworkImage(
          imageUrl: imageUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => _AssetAvatar(
            size: size,
            borderRadius: borderRadius,
          ),
          errorWidget: (_, _, _) => _AssetAvatar(
            size: size,
            borderRadius: borderRadius,
          ),
        ),
      );
    }

    return _AssetAvatar(
      size: size,
      borderRadius: borderRadius,
    );
  }
}

class _AssetAvatar extends StatelessWidget {
  const _AssetAvatar({
    required this.size,
    this.borderRadius,
  });

  final double size;
  final BorderRadius? borderRadius;

  Widget _clip(Widget child) {
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return ClipOval(child: child);
  }

  @override
  Widget build(BuildContext context) {
    return _clip(
      Image.asset(
        kDefaultDoctorAvatarAsset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _InitialsAvatar(
          size: size,
          initials: 'DX',
          backgroundColor: AppColors.primary,
          borderRadius: borderRadius,
        ),
      ),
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
    return 'DX';
  }
  if (parts.length == 1) {
    return parts.first.length >= 2
        ? parts.first.substring(0, 2).toUpperCase()
        : parts.first.toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
