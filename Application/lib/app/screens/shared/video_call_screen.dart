import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../services/webrtc_call_controller.dart';
import '../../state/audio_call_provider.dart';
import '../../state/audio_call_status.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/call_ui.dart';

/// Full-screen one-to-one video call on the shared WebRTC signaling path.
class VideoCallScreen extends StatefulWidget {
  const VideoCallScreen({super.key, this.peerName, this.peerAvatarUrl});

  final String? peerName;
  final String? peerAvatarUrl;

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen>
    with WidgetsBindingObserver {
  bool _bootstrapped = false;
  bool _permissionsDenied = false;
  String? _localError;
  bool _minimizing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_bootstrap()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = context.read<WebrtcCallController>();
    if (state == AppLifecycleState.paused) {
      unawaited(controller.session.setCameraEnabled(false));
    } else if (state == AppLifecycleState.resumed) {
      final enabled = context.read<AudioCallProvider>().cameraEnabled;
      unawaited(controller.session.setCameraEnabled(enabled));
    }
  }

  Future<void> _bootstrap() async {
    if (_bootstrapped) {
      return;
    }
    _bootstrapped = true;

    final statuses = await [Permission.microphone, Permission.camera].request();
    final mic =
        statuses[Permission.microphone] ?? await Permission.microphone.status;
    final camera =
        statuses[Permission.camera] ?? await Permission.camera.status;
    _permissionsDenied = mic.isPermanentlyDenied || camera.isPermanentlyDenied;
    if (!mic.isGranted || !camera.isGranted) {
      if (!mounted) {
        return;
      }
      setState(() {
        _localError = _permissionsDenied
            ? 'Camera and microphone access is blocked. Enable them in Settings.'
            : 'Camera and microphone permissions are required for video calls.';
      });
      context.read<AudioCallProvider>().notifyFailed(
        'Camera or microphone permission denied.',
      );
      return;
    }

    if (!mounted) {
      return;
    }
    final provider = context.read<AudioCallProvider>();
    final controller = context.read<WebrtcCallController>();
    provider.setCallUiMinimized(false);
    controller.video = true;
    await controller.bootstrap(provider);
    if (mounted) {
      setState(() {});
    }
  }

  void _minimize() {
    if (_minimizing) {
      return;
    }
    _minimizing = true;
    context.read<AudioCallProvider>().setCallUiMinimized(true);
    Navigator.of(context).pop();
  }

  Future<void> _handleTerminal(
    AudioCallProvider provider,
    WebrtcCallController controller,
  ) async {
    if (controller.ending) {
      return;
    }
    await controller.endCall(provider);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Consumer2<AudioCallProvider, WebrtcCallController>(
        builder: (context, provider, controller, child) {
          if (isAudioCallTerminal(provider.status) &&
              !controller.ending &&
              !_minimizing) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || _minimizing) {
                return;
              }
              unawaited(_handleTerminal(provider, controller));
            });
          }

          final name = widget.peerName ?? provider.peerName ?? 'Video call';
          final avatar = widget.peerAvatarUrl ?? provider.peerAvatarUrl;
          final subtitle = controller.subtitleFor(provider);
          final localRenderer = controller.localRenderer;
          final remoteRenderer = controller.remoteRenderer;
          final isOutgoingRing =
              provider.status == AudioCallStatus.calling && provider.isCaller;

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) {
                _minimize();
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (controller.hasRemoteVideo &&
                    remoteRenderer != null &&
                    remoteRenderer.srcObject != null)
                  Positioned.fill(
                    child: RTCVideoView(
                      remoteRenderer,
                      objectFit:
                          RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    ),
                  )
                else
                  const DecoratedBox(
                    decoration: BoxDecoration(gradient: CallUi.backgroundGradient),
                    child: SizedBox.expand(),
                  ),
                if (!controller.hasRemoteVideo)
                  Center(
                    child: CallPeerHeader(
                      name: name,
                      avatarUrl: avatar,
                      isVideo: true,
                      subtitle: subtitle,
                    ),
                  ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              width: 48.w,
                              height: 48.w,
                              child: CallMinimizeButton(onPressed: _minimize),
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    name,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.label.copyWith(
                                      color: AppColors.textOnSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.heroMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 48.w, height: 48.w),
                          ],
                        ),
                        if (isOutgoingRing) ...[
                          SizedBox(height: 12.h),
                          const CallingIndicator(),
                        ],
                        if (_localError != null) ...[
                          SizedBox(height: 8.h),
                          AppErrorBox(message: _localError!),
                          if (_permissionsDenied)
                            TextButton(
                              onPressed: openAppSettings,
                              child: const Text('Open Settings'),
                            ),
                        ],
                        const Spacer(),
                        if (provider.status == AudioCallStatus.reconnecting)
                          Container(
                            margin: EdgeInsets.only(bottom: 12.h),
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 8.h,
                            ),
                            decoration: CallUi.panelDecoration,
                            child: Text(
                              audioCallStatusLabel(
                                AudioCallStatus.reconnecting,
                              ),
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.textOnSecondary,
                              ),
                            ),
                          ),
                        if (localRenderer != null)
                          Align(
                            alignment: Alignment.centerRight,
                            child: _LocalPreview(
                              renderer: localRenderer,
                              cameraEnabled: provider.cameraEnabled,
                              mirror: controller.frontCamera,
                            ),
                          ),
                        SizedBox(height: 20.h),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CallRoundControl(
                                icon: provider.muted
                                    ? Icons.mic_off_rounded
                                    : Icons.mic_rounded,
                                label: 'Mute',
                                active: provider.muted,
                                size: 52.w,
                                onPressed: () async {
                                  final next = !provider.muted;
                                  await controller.session.setMuted(next);
                                  provider.setMuted(next);
                                },
                              ),
                              SizedBox(width: 12.w),
                              CallRoundControl(
                                icon: provider.cameraEnabled
                                    ? Icons.videocam_rounded
                                    : Icons.videocam_off_rounded,
                                label: 'Camera',
                                active: !provider.cameraEnabled,
                                size: 52.w,
                                onPressed: () async {
                                  final next = !provider.cameraEnabled;
                                  await controller.session.setCameraEnabled(next);
                                  provider.setCameraEnabled(next);
                                  setState(() {});
                                },
                              ),
                              SizedBox(width: 12.w),
                              CallRoundControl(
                                icon: Icons.call_end_rounded,
                                label: 'End',
                                background: AppColors.error,
                                size: 52.w,
                                onPressed: () async {
                                  await controller.endCall(provider);
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                              ),
                              SizedBox(width: 12.w),
                              CallRoundControl(
                                icon: Icons.cameraswitch_rounded,
                                label: 'Flip',
                                size: 52.w,
                                onPressed: () async {
                                  await controller.session.switchCamera();
                                  if (mounted) {
                                    setState(() {
                                      controller.frontCamera =
                                          !controller.frontCamera;
                                    });
                                  }
                                },
                              ),
                              SizedBox(width: 12.w),
                              CallRoundControl(
                                icon: provider.speakerOn
                                    ? Icons.volume_up_rounded
                                    : Icons.hearing_rounded,
                                label: 'Speaker',
                                active: provider.speakerOn,
                                size: 52.w,
                                onPressed: () async {
                                  final next = !provider.speakerOn;
                                  await controller.session.setSpeaker(next);
                                  provider.setSpeaker(next);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _LocalPreview extends StatelessWidget {
  const _LocalPreview({
    required this.renderer,
    required this.cameraEnabled,
    required this.mirror,
  });

  final RTCVideoRenderer renderer;
  final bool cameraEnabled;
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16.r),
      child: SizedBox(
        width: 110.w,
        height: 156.h,
        child: cameraEnabled && renderer.srcObject != null
            ? RTCVideoView(
                renderer,
                mirror: mirror,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              )
            : ColoredBox(
                color: AppColors.secondary.withValues(alpha: 0.72),
                child: Center(
                  child: Icon(
                    Icons.videocam_off_rounded,
                    color: AppColors.heroMuted,
                    size: 28.sp,
                  ),
                ),
              ),
      ),
    );
  }
}
