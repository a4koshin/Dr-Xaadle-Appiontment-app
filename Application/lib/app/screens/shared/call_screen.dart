import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../state/call_provider.dart';
import '../../widgets/app_error_box.dart';

/// Full-screen Agora video call used by patients and doctors.
class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.appointmentId,
  });

  final String appointmentId;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  RtcEngine? _engine;
  int? _remoteUid;
  bool _localUserJoined = false;
  bool _isMuted = false;
  bool _isCameraOff = false;
  bool _isEnding = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startCall();
    });
  }

  @override
  void dispose() {
    _disposeEngine();
    super.dispose();
  }

  Future<void> _disposeEngine() async {
    final engine = _engine;
    _engine = null;
    if (engine == null) {
      return;
    }

    await engine.leaveChannel();
    await engine.release();
  }

  Future<bool> _requestPermissions() async {
    await [
      Permission.microphone,
      Permission.camera,
    ].request();

    final micGranted = await Permission.microphone.isGranted;
    final cameraGranted = await Permission.camera.isGranted;
    return micGranted && cameraGranted;
  }

  Future<void> _startCall() async {
    final hasPermission = await _requestPermissions();
    if (!hasPermission) {
      if (!mounted) {
        return;
      }
      setState(() {
        _localError = 'Camera and microphone permissions are required.';
      });
      return;
    }

    if (!mounted) {
      return;
    }

    final callProvider = context.read<CallProvider>();
    final success = await callProvider.startCall(widget.appointmentId);

    if (!success || !mounted) {
      return;
    }

    if (callProvider.agoraAppId == null ||
        callProvider.agoraToken == null ||
        callProvider.agoraChannel == null) {
      if (!mounted) {
        return;
      }
      setState(() {
        _localError = 'Could not load call credentials.';
      });
      return;
    }

    await _initAgora(callProvider);
  }

  Future<void> _initAgora(CallProvider callProvider) async {
    final engine = createAgoraRtcEngine();
    _engine = engine;

    await engine.initialize(
      RtcEngineContext(
        appId: callProvider.agoraAppId!,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ),
    );

    engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          if (!mounted) {
            return;
          }
          setState(() {
            _localUserJoined = true;
          });
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          if (!mounted) {
            return;
          }
          setState(() {
            _remoteUid = remoteUid;
          });
        },
        onUserOffline: (connection, remoteUid, reason) {
          if (!mounted) {
            return;
          }
          setState(() {
            if (_remoteUid == remoteUid) {
              _remoteUid = null;
            }
          });
        },
      ),
    );

    await engine.enableVideo();
    await engine.startPreview();
    await engine.joinChannel(
      token: callProvider.agoraToken!,
      channelId: callProvider.agoraChannel!,
      uid: callProvider.agoraUid,
      options: const ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileCommunication,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
      ),
    );
  }

  Future<void> _toggleMute() async {
    final engine = _engine;
    if (engine == null) {
      return;
    }

    final nextMuted = !_isMuted;
    await engine.muteLocalAudioStream(nextMuted);
    setState(() {
      _isMuted = nextMuted;
    });
  }

  Future<void> _toggleCamera() async {
    final engine = _engine;
    if (engine == null) {
      return;
    }

    final nextCameraOff = !_isCameraOff;
    await engine.muteLocalVideoStream(nextCameraOff);
    setState(() {
      _isCameraOff = nextCameraOff;
    });
  }

  Future<void> _switchCamera() async {
    await _engine?.switchCamera();
  }

  Future<void> _endCall() async {
    if (_isEnding) {
      return;
    }

    setState(() {
      _isEnding = true;
    });

    await _disposeEngine();

    if (!mounted) {
      return;
    }

    final callProvider = context.read<CallProvider>();
    await callProvider.endCall();
    callProvider.clearCall();

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Consumer<CallProvider>(
          builder: (context, callProvider, child) {
            if (_localError != null) {
              return _ErrorView(
                message: _localError!,
                onBack: () => Navigator.of(context).pop(),
              );
            }

            if (callProvider.isLoading && _engine == null) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 16),
                    Text(
                      'Connecting to call...',
                      style: TextStyle(color: AppColors.textOnPrimary),
                    ),
                  ],
                ),
              );
            }

            if (callProvider.errorMessage != null && _engine == null) {
              return _ErrorView(
                message: callProvider.errorMessage!,
                onBack: () => Navigator.of(context).pop(),
              );
            }

            return Stack(
              children: [
                Positioned.fill(child: _buildRemoteVideo(callProvider)),
                if (_localUserJoined && _engine != null && !_isCameraOff)
                  Positioned(
                    top: 16,
                    right: 16,
                    width: 110,
                    height: 150,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AgoraVideoView(
                        controller: VideoViewController(
                          rtcEngine: _engine!,
                          canvas: const VideoCanvas(uid: 0),
                        ),
                      ),
                    ),
                  ),
                if (_isCameraOff)
                  const Positioned(
                    top: 16,
                    right: 16,
                    child: _CameraOffBadge(),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 24,
                  child: _CallControls(
                    isMuted: _isMuted,
                    isCameraOff: _isCameraOff,
                    isEnding: _isEnding || callProvider.isLoading,
                    onToggleMute: _toggleMute,
                    onToggleCamera: _toggleCamera,
                    onSwitchCamera: _switchCamera,
                    onEndCall: _endCall,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildRemoteVideo(CallProvider callProvider) {
    final engine = _engine;
    if (engine == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: 16),
            Text(
              'Starting video...',
              style: TextStyle(color: AppColors.textOnPrimary),
            ),
          ],
        ),
      );
    }

    if (_remoteUid == null) {
      return Center(
        child: Text(
          'Waiting for the other person to join...',
          style: AppTextStyles.body.copyWith(color: AppColors.textOnPrimary),
          textAlign: TextAlign.center,
        ),
      );
    }

    return AgoraVideoView(
      controller: VideoViewController.remote(
        rtcEngine: engine,
        canvas: VideoCanvas(uid: _remoteUid),
        connection: RtcConnection(channelId: callProvider.agoraChannel),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onBack,
  });

  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppErrorBox(message: message),
          const SizedBox(height: 20),
          TextButton(
            onPressed: onBack,
            child: Text(
              'Go back',
              style: AppTextStyles.label.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraOffBadge extends StatelessWidget {
  const _CameraOffBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 150,
      decoration: BoxDecoration(
        color: AppColors.overlay,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.videocam_off_rounded,
        color: AppColors.textOnPrimary,
        size: 36,
      ),
    );
  }
}

class _CallControls extends StatelessWidget {
  const _CallControls({
    required this.isMuted,
    required this.isCameraOff,
    required this.isEnding,
    required this.onToggleMute,
    required this.onToggleCamera,
    required this.onSwitchCamera,
    required this.onEndCall,
  });

  final bool isMuted;
  final bool isCameraOff;
  final bool isEnding;
  final VoidCallback onToggleMute;
  final VoidCallback onToggleCamera;
  final VoidCallback onSwitchCamera;
  final VoidCallback onEndCall;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ControlButton(
          icon: isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
          label: isMuted ? 'Unmute' : 'Mute',
          onPressed: isEnding ? null : onToggleMute,
        ),
        const SizedBox(width: 16),
        _ControlButton(
          icon: isCameraOff
              ? Icons.videocam_off_rounded
              : Icons.videocam_rounded,
          label: isCameraOff ? 'Camera on' : 'Camera off',
          onPressed: isEnding ? null : onToggleCamera,
        ),
        const SizedBox(width: 16),
        _ControlButton(
          icon: Icons.cameraswitch_rounded,
          label: 'Flip',
          onPressed: isEnding ? null : onSwitchCamera,
        ),
        const SizedBox(width: 16),
        _ControlButton(
          icon: Icons.call_end_rounded,
          label: 'End',
          backgroundColor: AppColors.error,
          onPressed: isEnding ? null : onEndCall,
        ),
      ],
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.backgroundColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: backgroundColor ?? AppColors.secondary.withValues(alpha: 0.85),
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(icon, color: AppColors.textOnPrimary),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textOnPrimary,
          ),
        ),
      ],
    );
  }
}
