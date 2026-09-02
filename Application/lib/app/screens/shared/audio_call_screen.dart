import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../services/webrtc_call_controller.dart';
import '../../state/audio_call_provider.dart';
import '../../state/audio_call_status.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/call_ui.dart';

/// Full-screen one-to-one audio call.
class AudioCallScreen extends StatefulWidget {
  const AudioCallScreen({super.key, this.peerName, this.peerAvatarUrl});

  final String? peerName;
  final String? peerAvatarUrl;

  @override
  State<AudioCallScreen> createState() => _AudioCallScreenState();
}

class _AudioCallScreenState extends State<AudioCallScreen> {
  bool _bootstrapped = false;
  bool _permissionsDenied = false;
  String? _localError;
  bool _minimizing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_bootstrap()));
  }

  @override
  void dispose() {
    // Keep the WebRTC session alive when minimizing; never touch Provider here
    // because the element may already be deactivated.
    super.dispose();
  }

  Future<void> _bootstrap() async {
    if (_bootstrapped) {
      return;
    }
    _bootstrapped = true;

    final granted = await Permission.microphone.request();
    _permissionsDenied = granted.isPermanentlyDenied;
    if (!granted.isGranted) {
      if (!mounted) {
        return;
      }
      setState(() {
        _localError = _permissionsDenied
            ? 'Microphone access is blocked. Enable it in Settings to place audio calls.'
            : 'Microphone permission is required for audio calls.';
      });
      context.read<AudioCallProvider>().notifyFailed(
        'Microphone permission denied.',
      );
      return;
    }

    if (!mounted) {
      return;
    }
    final provider = context.read<AudioCallProvider>();
    final controller = context.read<WebrtcCallController>();
    provider.setCallUiMinimized(false);
    controller.video = false;
    await controller.bootstrap(provider);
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
      backgroundColor: AppColors.secondary,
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

          final name = widget.peerName ?? provider.peerName ?? 'Audio call';
          final avatar = widget.peerAvatarUrl ?? provider.peerAvatarUrl;
          final subtitle = controller.subtitleFor(provider);
          final isOutgoingRing =
              provider.status == AudioCallStatus.calling && provider.isCaller;

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) {
                _minimize();
              }
            },
            child: CallScreenShell(
              topLeading: CallMinimizeButton(onPressed: _minimize),
              body: Column(
                children: [
                  const Spacer(flex: 2),
                  CallPeerHeader(
                    name: name,
                    avatarUrl: avatar,
                    isVideo: false,
                    subtitle: subtitle,
                  ),
                  if (isOutgoingRing) ...[
                    SizedBox(height: 20.h),
                    const CallingIndicator(),
                  ],
                  if (_localError != null) ...[
                    SizedBox(height: 16.h),
                    AppErrorBox(message: _localError!),
                    if (_permissionsDenied)
                      TextButton(
                        onPressed: openAppSettings,
                        child: const Text('Open Settings'),
                      ),
                  ],
                  const Spacer(flex: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CallRoundControl(
                          icon: provider.muted
                              ? Icons.mic_off_rounded
                              : Icons.mic_rounded,
                          label: provider.muted ? 'Unmute' : 'Mute',
                          active: provider.muted,
                          onPressed: () async {
                            final next = !provider.muted;
                            await controller.session.setMuted(next);
                            provider.setMuted(next);
                          },
                        ),
                        SizedBox(width: 20.w),
                        CallRoundControl(
                          icon: Icons.call_end_rounded,
                          label: 'End',
                          background: AppColors.error,
                          onPressed: () async {
                            await controller.endCall(provider);
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                        ),
                        SizedBox(width: 20.w),
                        CallRoundControl(
                          icon: provider.speakerOn
                              ? Icons.volume_up_rounded
                              : Icons.hearing_rounded,
                          label: 'Speaker',
                          active: provider.speakerOn,
                          onPressed: () async {
                            final next = !provider.speakerOn;
                            await controller.session.setSpeaker(next);
                            provider.setSpeaker(next);
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12.h),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
