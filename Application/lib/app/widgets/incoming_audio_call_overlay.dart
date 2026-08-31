import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import '../screens/patient/widgets/doctor_avatar.dart';
import '../services/incoming_call_android.dart';
import '../state/audio_call_provider.dart';
import '../../../router/app_router.dart';

/// Full-screen overlay shown when an audio call is ringing.
class IncomingAudioCallOverlay extends StatelessWidget {
  const IncomingAudioCallOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AudioCallProvider>(
      builder: (context, callProvider, child) {
        if (!callProvider.hasIncomingCall) {
          return const SizedBox.shrink();
        }

        final name = callProvider.peerName ?? 'Incoming call';

        return Material(
          color: Colors.black.withValues(alpha: 0.92),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 32.h),
              child: Column(
                children: [
                  const Spacer(),
                  DoctorAvatar(
                    name: name,
                    imageUrl: callProvider.peerAvatarUrl,
                    size: 96.sp,
                    backgroundColor: AppColors.primary,
                  ),
                  SizedBox(height: 28.h),
                  Text(
                    callProvider.isVideoCall
                        ? 'Incoming video call'
                        : 'Incoming audio call',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.heading2.copyWith(color: Colors.white),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: _CallActionButton(
                          label: 'Decline',
                          backgroundColor: const Color(0xFFE53935),
                          icon: Icons.call_end_rounded,
                          onPressed: () {
                            IncomingCallAndroid.dismiss(
                              callId: callProvider.activeCall?.callId,
                            );
                            callProvider.rejectIncoming();
                          },
                        ),
                      ),
                      SizedBox(width: 20.w),
                      Expanded(
                        child: _CallActionButton(
                          label: 'Accept',
                          backgroundColor: AppColors.primary,
                          icon: callProvider.isVideoCall
                              ? Icons.videocam_rounded
                              : Icons.call_rounded,
                          onPressed: () {
                            if (IncomingCallAndroid.isAndroid) {
                              IncomingCallAndroid.dismiss(
                                callId: callProvider.activeCall?.callId,
                              );
                            } else {
                              IncomingCallAndroid.answerNative();
                            }
                            callProvider.acceptIncoming();
                            if (callProvider.isVideoCall) {
                              AppRouter.goVideoCall(
                                null,
                                peerName: name,
                                peerAvatarUrl: callProvider.peerAvatarUrl,
                              );
                            } else {
                              AppRouter.goAudioCall(
                                null,
                                peerName: name,
                                peerAvatarUrl: callProvider.peerAvatarUrl,
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CallActionButton extends StatelessWidget {
  const _CallActionButton({
    required this.label,
    required this.backgroundColor,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final Color backgroundColor;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: backgroundColor,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 64.w,
              height: 64.h,
              child: Icon(icon, color: Colors.white, size: 28.sp),
            ),
          ),
        ),
        SizedBox(height: 10.h),
        Text(label, style: AppTextStyles.label.copyWith(color: Colors.white)),
      ],
    );
  }
}
