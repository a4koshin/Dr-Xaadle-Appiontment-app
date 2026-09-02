import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import '../screens/patient/widgets/doctor_avatar.dart';

/// Shared visual tokens for call surfaces (incoming, outgoing, active).
abstract final class CallUi {
  static const backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.secondary,
      Color(0xFF0A2540),
      Color(0xFF061A40),
    ],
    stops: [0.0, 0.45, 1.0],
  );

  static BoxDecoration get panelDecoration => BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.heroBadge),
      );
}

/// Top-left control that minimizes the call UI without hanging up.
class CallMinimizeButton extends StatelessWidget {
  const CallMinimizeButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Minimize',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface.withValues(alpha: 0.12),
        foregroundColor: AppColors.textOnSecondary,
      ),
      icon: Icon(Icons.keyboard_arrow_down_rounded, size: 26.sp),
    );
  }
}

/// Compact pill showing call type (audio / video).
class CallTypeChip extends StatelessWidget {
  const CallTypeChip({super.key, required this.isVideo});

  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isVideo ? Icons.videocam_rounded : Icons.call_rounded,
            size: 14.sp,
            color: AppColors.primary,
          ),
          SizedBox(width: 6.w),
          Text(
            isVideo ? 'Video' : 'Audio',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Caller identity block used on ringing and active audio calls.
class CallPeerHeader extends StatelessWidget {
  const CallPeerHeader({
    super.key,
    required this.name,
    this.avatarUrl,
    this.subtitle,
    this.isVideo = false,
    this.avatarSize,
  });

  final String name;
  final String? avatarUrl;
  final String? subtitle;
  final bool isVideo;
  final double? avatarSize;

  @override
  Widget build(BuildContext context) {
    final size = avatarSize ?? 104.sp;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CallTypeChip(isVideo: isVideo),
        SizedBox(height: 24.h),
        Container(
          padding: EdgeInsets.all(4.w),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.55),
              width: 2.w,
            ),
          ),
          child: DoctorAvatar(
            name: name,
            imageUrl: avatarUrl,
            size: size,
            backgroundColor: AppColors.primaryDark,
          ),
        ),
        SizedBox(height: 20.h),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.heading2.copyWith(
            color: AppColors.textOnSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          SizedBox(height: 8.h),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.heroMuted),
          ),
        ],
      ],
    );
  }
}

/// Circular call control (mute, speaker, end, etc.).
class CallRoundControl extends StatelessWidget {
  const CallRoundControl({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
    this.background,
    this.size,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool active;
  final Color? background;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final buttonSize = size ?? 60.w;
    final color = background ??
        (active
            ? AppColors.primary
            : AppColors.surface.withValues(alpha: 0.14));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: buttonSize,
              height: buttonSize,
              child: Icon(
                icon,
                color: AppColors.textOnPrimary,
                size: (buttonSize * 0.42).sp,
              ),
            ),
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: AppColors.heroMuted),
        ),
      ],
    );
  }
}

/// Accept / decline pair for incoming calls.
class IncomingCallActions extends StatelessWidget {
  const IncomingCallActions({
    super.key,
    required this.isVideo,
    required this.onDecline,
    required this.onAccept,
  });

  final bool isVideo;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        CallRoundControl(
          icon: Icons.call_end_rounded,
          label: 'Decline',
          background: AppColors.error,
          onPressed: onDecline,
        ),
        CallRoundControl(
          icon: isVideo ? Icons.videocam_rounded : Icons.call_rounded,
          label: 'Accept',
          background: AppColors.primary,
          onPressed: onAccept,
        ),
      ],
    );
  }
}

/// Full-screen branded scaffold for call flows.
class CallScreenShell extends StatelessWidget {
  const CallScreenShell({
    super.key,
    required this.body,
    this.topLeading,
    this.topTrailing,
  });

  final Widget body;
  final Widget? topLeading;
  final Widget? topTrailing;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: CallUi.backgroundGradient),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          child: Column(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 48.w,
                    height: 48.w,
                    child: topLeading ?? const SizedBox.shrink(),
                  ),
                  Expanded(
                    child: Text(
                      'Dr Xaadle',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.heroMuted,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48.w,
                    height: 48.w,
                    child: topTrailing ?? const SizedBox.shrink(),
                  ),
                ],
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated dots shown while an outgoing call is ringing.
class CallingIndicator extends StatefulWidget {
  const CallingIndicator({super.key});

  @override
  State<CallingIndicator> createState() => _CallingIndicatorState();
}

class _CallingIndicatorState extends State<CallingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final phase = ((_controller.value * 3) - index).clamp(0.0, 1.0);
            return Container(
              width: 8.w,
              height: 8.w,
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(
                  alpha: 0.35 + (phase * 0.65),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
