import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import '../models/audio_call_model.dart';
import '../services/webrtc_call_controller.dart';
import '../state/audio_call_provider.dart';
import '../state/audio_call_status.dart';

/// Floating bar shown when a WebRTC call is minimized so the user can return.
class ActiveCallBar extends StatelessWidget {
  const ActiveCallBar({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudioCallProvider>();
    final controller = context.watch<WebrtcCallController>();

    if (!provider.isInActiveCall ||
        !provider.callUiMinimized ||
        provider.hasIncomingCall) {
      return const SizedBox.shrink();
    }

    final name = provider.peerName ?? 'Call';
    final statusText = provider.status == AudioCallStatus.connected
        ? formatAudioCallDuration(controller.elapsed)
        : audioCallStatusLabel(provider.status);

    return Positioned(
      left: 16.w,
      right: 16.w,
      bottom: 16.h,
      child: SafeArea(
        top: false,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16.r),
            onTap: () {
              provider.setCallUiMinimized(false);
              if (provider.isVideoCall) {
                AppRouter.goVideoCall(
                  context,
                  peerName: name,
                  peerAvatarUrl: provider.peerAvatarUrl,
                );
              } else {
                AppRouter.goAudioCall(
                  context,
                  peerName: name,
                  peerAvatarUrl: provider.peerAvatarUrl,
                );
              }
            },
            child: Ink(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.45),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      provider.isVideoCall
                          ? Icons.videocam_rounded
                          : Icons.call_rounded,
                      color: AppColors.primary,
                      size: 20.sp,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.textOnSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          statusText,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.heroMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'End call',
                    onPressed: () =>
                        context.read<WebrtcCallController>().endCall(provider),
                    icon: Icon(
                      Icons.call_end_rounded,
                      color: AppColors.error,
                      size: 22.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
