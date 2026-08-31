import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/user_role.dart';
import '../../state/appointment_provider.dart';
import '../../state/auth_provider.dart';
import '../../state/call_provider.dart';
import '../../state/call_status.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../../router/app_router.dart';
import '../../utils/avatar_url.dart';
import '../patient/widgets/chat_avatar.dart';
import '../patient/widgets/doctor_avatar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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

  DateTime? _callStartedAt;
  Duration _callDuration = Duration.zero;
  Timer? _timerTicker;

  static const _backgroundGradient = RadialGradient(
    center: Alignment(0, -0.15),
    radius: 1.1,
    colors: [
      Color(0xFF1A3D32),
      Color(0xFF0F1F1A),
      Color(0xFF050807),
    ],
    stops: [0.0, 0.55, 1.0],
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DoctorProvider>().loadProfile();
      context
          .read<AppointmentProvider>()
          .loadAppointmentById(widget.appointmentId);
      _startCall();
    });
  }

  @override
  void dispose() {
    _timerTicker?.cancel();
    _disposeEngine();
    super.dispose();
  }

  void _startCallTimer() {
    _callStartedAt ??= DateTime.now();
    _timerTicker?.cancel();
    _timerTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _callStartedAt == null) {
        return;
      }
      setState(() {
        _callDuration = DateTime.now().difference(_callStartedAt!);
      });
    });
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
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
    final statuses = await [
      Permission.microphone,
      Permission.camera,
    ].request();

    final micStatus =
        statuses[Permission.microphone] ?? await Permission.microphone.status;
    final cameraStatus =
        statuses[Permission.camera] ?? await Permission.camera.status;

    _permissionsPermanentlyDenied =
        micStatus.isPermanentlyDenied || cameraStatus.isPermanentlyDenied;

    return micStatus.isGranted && cameraStatus.isGranted;
  }

  bool _permissionsPermanentlyDenied = false;

  Future<void> _startCall() async {
    final hasPermission = await _requestPermissions();
    if (!hasPermission) {
      if (!mounted) {
        return;
      }
      setState(() {
        _localError = _permissionsPermanentlyDenied
            ? 'Camera and microphone access is blocked. Enable them in Settings to join the call.'
            : 'Camera and microphone permissions are required for video calls.';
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
          _startCallTimer();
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

    _timerTicker?.cancel();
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

  void _openChat() {
    AppRouter.goChatConversation(context, widget.appointmentId);
  }

  _CallParticipant _remoteParticipant(BuildContext context) {
    final role = context.read<AuthProvider>().userRole;
    final doctorProvider = context.read<DoctorProvider>();
    final appointment =
        context.read<AppointmentProvider>().currentAppointment;

    if (role == UserRole.doctor) {
      final patientName = appointment?.patient?.fullName.trim();
      final name = (patientName != null && patientName.isNotEmpty)
          ? patientName
          : 'Patient';
      return _CallParticipant(
        name: name,
        subtitle: 'Patient',
        initials: chatInitialsFromName(name),
        avatarUrl: uploadedAvatarUrl(appointment?.patient?.avatarUrl),
        avatarColor: AppColors.navActive,
      );
    }

    final doctorUser = doctorProvider.doctorUser;
    final doctorName = doctorUser?.fullName.trim();
    final name = (doctorName != null && doctorName.isNotEmpty)
        ? doctorName
        : 'Dr. Xaadle';
    final specialty =
        doctorUser?.doctorProfile?.specialization ?? 'Internal Medicine';

    return _CallParticipant(
      name: name,
      subtitle: specialty,
      initials: chatInitialsFromName(name),
      avatarUrl: doctorUser?.displayAvatarUrl,
      avatarColor: AppColors.navActive,
    );
  }

  String _localInitials(BuildContext context) {
    final user = context.read<AuthProvider>().currentUser;
    final name = user?.fullName.trim();
    if (name != null && name.isNotEmpty) {
      return chatInitialsFromName(name);
    }
    return 'AY';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Consumer<CallProvider>(
        builder: (context, callProvider, child) {
          if (callProvider.callStatus == CallStatus.ended && !_isEnding) {
            WidgetsBinding.instance.addPostFrameCallback((_) async {
              if (!mounted || _isEnding) {
                return;
              }
              setState(() {
                _isEnding = true;
              });
              _timerTicker?.cancel();
              await _disposeEngine();
              callProvider.clearCall();
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            });
          }

          if (_localError != null) {
            return _CallBackground(
              child: _ErrorView(
                message: _localError!,
                onBack: () => Navigator.of(context).pop(),
                onRetry: _permissionsPermanentlyDenied
                    ? null
                    : () {
                        setState(() {
                          _localError = null;
                        });
                        _startCall();
                      },
                onOpenSettings: _permissionsPermanentlyDenied
                    ? () => openAppSettings()
                    : null,
              ),
            );
          }

          if (callProvider.isLoading && _engine == null) {
            return _CallBackground(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 16.h),
                    Text(
                      'Connecting to call...',
                      style: TextStyle(color: AppColors.textOnPrimary),
                    ),
                  ],
                ),
              ),
            );
          }

          if (callProvider.errorMessage != null && _engine == null) {
            return _CallBackground(
              child: _ErrorView(
                message: callProvider.errorMessage!,
                onBack: () => Navigator.of(context).pop(),
              ),
            );
          }

          final remote = _remoteParticipant(context);
          final localInitials = _localInitials(context);
          final localAvatarUrl = context
              .read<AuthProvider>()
              .currentUser
              ?.displayAvatarUrl;

          return Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(gradient: _backgroundGradient),
              ),
              if (_remoteUid != null && _engine != null)
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.12,
                    child: AgoraVideoView(
                      controller: VideoViewController.remote(
                        rtcEngine: _engine!,
                        canvas: VideoCanvas(uid: _remoteUid),
                        connection:
                            RtcConnection(channelId: callProvider.agoraChannel),
                      ),
                    ),
                  ),
                ),
              SafeArea(
                child: Stack(
                  children: [
                    Positioned(
                      top: 8,
                      left: 20,
                      right: 20,
                      child: Row(
                        children: [
                          _StatusPill(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8.w,
                                  height: 8.h,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  _formatDuration(_callDuration),
                                  style: AppTextStyles.label.copyWith(
                                    color: AppColors.textOnPrimary,
                                    fontSize: 13.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          _StatusPill(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  AppIconly.shield,
                                  color: AppColors.primary,
                                  size: 14.sp,
                                ),
                                SizedBox(width: 6.w),
                                Text(
                                  'Encrypted',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textOnPrimary,
                                    fontSize: 12.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 56,
                      right: 20,
                      child: _LocalPipView(
                        engine: _engine,
                        showVideo:
                            _localUserJoined && _engine != null && !_isCameraOff,
                        initials: localInitials,
                        avatarUrl: localAvatarUrl,
                      ),
                    ),
                    Center(
                      child: _RemoteParticipantView(participant: remote),
                    ),
                    Positioned(
                      left: 24,
                      right: 24,
                      bottom: 112,
                      child: _TranscriptionPill(
                        text: "Let's look at your readings from this week.",
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 28,
                      child: _CallControlsBar(
                        isMuted: _isMuted,
                        isCameraOff: _isCameraOff,
                        isEnding: _isEnding || callProvider.isLoading,
                        onToggleMute: _toggleMute,
                        onToggleCamera: _toggleCamera,
                        onSwitchCamera: _switchCamera,
                        onOpenChat: _openChat,
                        onEndCall: _endCall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CallBackground extends StatelessWidget {
  const _CallBackground({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: _CallScreenState._backgroundGradient,
      ),
      child: SafeArea(child: child),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: child,
    );
  }
}

class _LocalPipView extends StatelessWidget {
  const _LocalPipView({
    required this.engine,
    required this.showVideo,
    required this.initials,
    this.avatarUrl,
  });

  final RtcEngine? engine;
  final bool showVideo;
  final String initials;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104.w,
      height: 140.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18.r),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1E3A5F),
            Color(0xFF0A1220),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (showVideo && engine != null)
            AgoraVideoView(
              controller: VideoViewController(
                rtcEngine: engine!,
                canvas: const VideoCanvas(uid: 0),
              ),
            )
          else
            Center(
              child: DoctorAvatar(
                name: initials,
                imageUrl: avatarUrl,
                size: 56.sp,
                backgroundColor: const Color(0xFF3B6FD9),
              ),
            ),
          Positioned(
            left: 10,
            bottom: 10,
            child: Text(
              'You',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textOnPrimary,
                fontSize: 12.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemoteParticipantView extends StatelessWidget {
  const _RemoteParticipantView({required this.participant});

  final _CallParticipant participant;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DoctorAvatar(
          name: participant.name,
          imageUrl: participant.avatarUrl,
          size: 112.sp,
          backgroundColor: participant.avatarColor,
        ),
        SizedBox(height: 18.h),
        Text(
          participant.name,
          style: AppTextStyles.heading3.copyWith(
            color: AppColors.textOnPrimary,
            fontSize: 22.sp,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          participant.subtitle,
          style: AppTextStyles.body.copyWith(
            color: AppColors.textOnPrimary.withValues(alpha: 0.55),
            fontSize: 15.sp,
          ),
        ),
      ],
    );
  }
}

class _TranscriptionPill extends StatelessWidget {
  const _TranscriptionPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Text(
        '“$text”',
        textAlign: TextAlign.center,
        style: AppTextStyles.body.copyWith(
          color: AppColors.textOnPrimary.withValues(alpha: 0.92),
          fontSize: 14.sp,
          height: 1.4,
        ),
      ),
    );
  }
}

class _CallControlsBar extends StatelessWidget {
  const _CallControlsBar({
    required this.isMuted,
    required this.isCameraOff,
    required this.isEnding,
    required this.onToggleMute,
    required this.onToggleCamera,
    required this.onSwitchCamera,
    required this.onOpenChat,
    required this.onEndCall,
  });

  final bool isMuted;
  final bool isCameraOff;
  final bool isEnding;
  final VoidCallback onToggleMute;
  final VoidCallback onToggleCamera;
  final VoidCallback onSwitchCamera;
  final VoidCallback onOpenChat;
  final VoidCallback onEndCall;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 28.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _ControlCircle(
            icon: isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
            onPressed: isEnding ? null : onToggleMute,
          ),
          _ControlCircle(
            icon: isCameraOff
                ? Icons.videocam_off_rounded
                : Icons.videocam_rounded,
            onPressed: isEnding ? null : onToggleCamera,
          ),
          _ControlCircle(
            icon: Icons.cameraswitch_rounded,
            onPressed: isEnding ? null : onSwitchCamera,
          ),
          _ControlCircle(
            icon: AppIconly.chat,
            onPressed: isEnding ? null : onOpenChat,
          ),
          _EndCallButton(
            onPressed: isEnding ? null : onEndCall,
          ),
        ],
      ),
    );
  }
}

class _ControlCircle extends StatelessWidget {
  const _ControlCircle({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF2A3330),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 52.w,
          height: 52.h,
          child: Icon(
            icon,
            color: AppColors.textOnPrimary,
            size: 22.sp,
          ),
        ),
      ),
    );
  }
}

class _EndCallButton extends StatelessWidget {
  const _EndCallButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.error.withValues(alpha: 0.55),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Material(
        color: AppColors.error,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 58.w,
            height: 58.h,
            child: Icon(
              Icons.call_end_rounded,
              color: AppColors.textOnPrimary,
              size: 26.sp,
            ),
          ),
        ),
      ),
    );
  }
}

class _CallParticipant {
  const _CallParticipant({
    required this.name,
    required this.subtitle,
    required this.initials,
    required this.avatarColor,
    this.avatarUrl,
  });

  final String name;
  final String subtitle;
  final String initials;
  final Color avatarColor;
  final String? avatarUrl;
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onBack,
    this.onRetry,
    this.onOpenSettings,
  });

  final String message;
  final VoidCallback onBack;
  final VoidCallback? onRetry;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(24.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppErrorBox(message: message),
          if (onRetry != null) ...[
            SizedBox(height: 16.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnPrimary,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: const Text('Try again'),
              ),
            ),
          ],
          if (onOpenSettings != null) ...[
            SizedBox(height: 12.h),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onOpenSettings,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textOnPrimary,
                  side: BorderSide(
                    color: AppColors.textOnPrimary.withValues(alpha: 0.35),
                  ),
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: const Text('Open Settings'),
              ),
            ),
          ],
          SizedBox(height: 12.h),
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
