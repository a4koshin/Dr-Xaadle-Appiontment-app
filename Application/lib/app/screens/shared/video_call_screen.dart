import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/audio_call_model.dart';
import '../../screens/patient/widgets/doctor_avatar.dart';
import '../../services/webrtc_audio_session.dart';
import '../../state/audio_call_provider.dart';
import '../../state/audio_call_status.dart';
import '../../utils/webrtc_log.dart';
import '../../widgets/app_error_box.dart';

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
  final WebrtcAudioSession _session = WebrtcAudioSession();
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  AudioCallProvider? _provider;
  Timer? _ticker;
  DateTime? _connectedAt;
  Duration _elapsed = Duration.zero;
  bool _starting = false;
  bool _ending = false;
  bool _offerSent = false;
  bool _answerSent = false;
  bool _remoteAnswerApplied = false;
  bool _pumping = false;
  bool _pumpQueued = false;
  bool _loggedWaitingForOffer = false;
  bool _permissionsDenied = false;
  bool _hasRemoteVideo = false;
  bool _frontCamera = true;
  String? _localError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _provider = context.read<AudioCallProvider>();
      _provider!.addListener(_onProviderChanged);
      unawaited(_bootstrap());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _provider?.removeListener(_onProviderChanged);
    _localRenderer.srcObject = null;
    _remoteRenderer.srcObject = null;
    unawaited(_localRenderer.dispose());
    unawaited(_remoteRenderer.dispose());
    unawaited(_session.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      unawaited(_session.setCameraEnabled(false));
    } else if (state == AppLifecycleState.resumed) {
      final enabled = _provider?.cameraEnabled ?? true;
      unawaited(_session.setCameraEnabled(enabled));
    }
  }

  void _onProviderChanged() {
    if (!mounted) {
      return;
    }
    unawaited(_pumpSignaling(context.read<AudioCallProvider>()));
  }

  Future<void> _bootstrap() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
    final granted = await _requestPermissions();
    if (!granted) {
      if (!mounted) {
        return;
      }
      setState(() {
        _localError = _permissionsDenied
            ? 'Camera and microphone access is blocked. Enable them in Settings to join the video call.'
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
    await provider.ensureIceServers();
    if (!mounted) {
      return;
    }
    await _startSession(provider);
    await _pumpSignaling(provider);
  }

  Future<bool> _requestPermissions() async {
    final statuses = await [Permission.microphone, Permission.camera].request();
    final mic =
        statuses[Permission.microphone] ?? await Permission.microphone.status;
    final camera =
        statuses[Permission.camera] ?? await Permission.camera.status;
    _permissionsDenied = mic.isPermanentlyDenied || camera.isPermanentlyDenied;
    return mic.isGranted && camera.isGranted;
  }

  Future<void> _startSession(AudioCallProvider provider) async {
    if (_starting || _session.isReady) {
      return;
    }
    _starting = true;
    try {
      await _session.start(
        video: true,
        iceServers: provider.iceServers,
        onIceCandidate: (candidate) {
          provider.sendIce({
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          });
        },
        onRemoteStream: (stream) {
          webrtcLog(
            'remote stream attached to renderer',
            extra: {
              'audioTracks': stream.getAudioTracks().length,
              'videoTracks': stream.getVideoTracks().length,
            },
          );
          _remoteRenderer.srcObject = stream;
          if (mounted) {
            setState(() {
              _hasRemoteVideo = stream.getVideoTracks().isNotEmpty;
            });
          }
        },
        onConnectionState: (state) {
          if (!mounted) {
            return;
          }
          if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
            _startTimer();
            provider.notifyConnected();
            provider.setReconnecting(false);
          } else if (state ==
              RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
            provider.setReconnecting(true);
            unawaited(_session.restartIce());
          } else if (state ==
              RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
            provider.notifyFailed('The video connection failed.');
          }
        },
      );
      _localRenderer.srcObject = _session.localStream;
      await _session.setMuted(provider.muted);
      await _session.setSpeaker(provider.speakerOn);
      await _session.setCameraEnabled(provider.cameraEnabled);
      if (mounted) {
        setState(() {});
      }
    } catch (error) {
      provider.notifyFailed('Could not start the camera or microphone.');
    } finally {
      _starting = false;
    }
  }

  Future<void> _pumpSignaling(AudioCallProvider provider) async {
    if (_pumping) {
      _pumpQueued = true;
      return;
    }
    _pumping = true;
    try {
      do {
        _pumpQueued = false;
        await _pumpSignalingOnce(provider);
      } while (_pumpQueued && mounted && !_ending);
    } finally {
      _pumping = false;
    }
  }

  Future<void> _pumpSignalingOnce(AudioCallProvider provider) async {
    if (!_session.isReady) {
      webrtcLog(
        'pump skipped (peer connection not ready)',
        callId: provider.activeCall?.callId,
      );
      return;
    }

    if (provider.shouldCreateOffer && !_offerSent) {
      _offerSent = true;
      webrtcLog(
        'caller creating offer',
        callId: provider.activeCall?.callId,
        extra: {'status': provider.status.name, 'video': true},
      );
      try {
        final offer = await _session.createOffer();
        if (offer.sdp != null) {
          provider.sendOffer(offer.sdp!);
        } else {
          _offerSent = false;
          _pumpQueued = true;
          webrtcLog('offer sdp was null', callId: provider.activeCall?.callId);
        }
      } catch (error) {
        _offerSent = false;
        _pumpQueued = true;
        webrtcLog(
          'createOffer failed',
          callId: provider.activeCall?.callId,
          extra: {'error': error.toString()},
        );
      }
    }

    final offerSdp = provider.peekPendingOffer();
    if (!provider.isCaller && offerSdp != null && !_answerSent) {
      webrtcLog(
        'callee creating answer',
        callId: provider.activeCall?.callId,
        extra: {'sdpChars': offerSdp.length, 'video': true},
      );
      try {
        final answer = await _session.createAnswer(offerSdp);
        if (answer.sdp != null) {
          _answerSent = true;
          provider.sendAnswer(answer.sdp!);
          provider.consumePendingOffer();
        } else {
          webrtcLog('answer sdp was null', callId: provider.activeCall?.callId);
        }
      } catch (error) {
        webrtcLog(
          'createAnswer failed',
          callId: provider.activeCall?.callId,
          extra: {'error': error.toString()},
        );
      }
    } else if (!provider.isCaller &&
        offerSdp == null &&
        !_answerSent &&
        provider.status == AudioCallStatus.connecting &&
        !_loggedWaitingForOffer) {
      _loggedWaitingForOffer = true;
      webrtcLog(
        'callee waiting for offer',
        callId: provider.activeCall?.callId,
      );
    }

    final answerSdp = provider.peekPendingAnswer();
    if (provider.isCaller && answerSdp != null && !_remoteAnswerApplied) {
      webrtcLog('caller applying answer', callId: provider.activeCall?.callId);
      try {
        await _session.setRemoteAnswer(answerSdp);
        _remoteAnswerApplied = true;
        provider.consumePendingAnswer();
      } catch (error) {
        webrtcLog(
          'setRemoteAnswer failed',
          callId: provider.activeCall?.callId,
          extra: {'error': error.toString()},
        );
      }
    }

    for (final candidate in provider.takePendingIce()) {
      await _session.addIceCandidate(candidate);
    }
  }

  void _startTimer() {
    _connectedAt ??= DateTime.now();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _connectedAt == null) {
        return;
      }
      setState(() {
        _elapsed = DateTime.now().difference(_connectedAt!);
      });
    });
  }

  Future<void> _end(AudioCallProvider provider) async {
    if (_ending) {
      return;
    }
    _ending = true;
    _ticker?.cancel();
    _localRenderer.srcObject = null;
    _remoteRenderer.srcObject = null;
    await _session.dispose();
    if (provider.status == AudioCallStatus.calling) {
      provider.cancelOutgoing();
    } else if (!isAudioCallTerminal(provider.status)) {
      provider.hangUp();
    }
    if (mounted) {
      Navigator.of(context).pop();
      provider.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Consumer<AudioCallProvider>(
        builder: (context, provider, child) {
          if (isAudioCallTerminal(provider.status) && !_ending) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || _ending) {
                return;
              }
              unawaited(_end(provider));
            });
          }

          final name = widget.peerName ?? provider.peerName ?? 'Video call';
          final avatar = widget.peerAvatarUrl ?? provider.peerAvatarUrl;
          final subtitle = provider.status == AudioCallStatus.connected
              ? formatAudioCallDuration(_elapsed)
              : (provider.errorMessage ??
                    audioCallStatusLabel(provider.status));

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) {
                return;
              }
              unawaited(_end(provider));
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: _hasRemoteVideo
                      ? RTCVideoView(
                          _remoteRenderer,
                          objectFit:
                              RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                        )
                      : Container(
                          color: const Color(0xFF050807),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                DoctorAvatar(
                                  name: name,
                                  imageUrl: avatar,
                                  size: 112.sp,
                                  backgroundColor: AppColors.primary,
                                ),
                                SizedBox(height: 20.h),
                                Text(
                                  name,
                                  style: AppTextStyles.heading2.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => unawaited(_end(provider)),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white70,
                              ),
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    name,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.label.copyWith(
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    subtitle,
                                    style: AppTextStyles.caption.copyWith(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 48.w),
                          ],
                        ),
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
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              audioCallStatusLabel(
                                AudioCallStatus.reconnecting,
                              ),
                              style: AppTextStyles.caption.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: _LocalPreview(
                            renderer: _localRenderer,
                            cameraEnabled: provider.cameraEnabled,
                            mirror: _frontCamera,
                          ),
                        ),
                        SizedBox(height: 20.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _RoundControl(
                              icon: provider.muted
                                  ? Icons.mic_off_rounded
                                  : Icons.mic_rounded,
                              label: 'Mute',
                              active: provider.muted,
                              onPressed: () async {
                                final next = !provider.muted;
                                await _session.setMuted(next);
                                provider.setMuted(next);
                              },
                            ),
                            _RoundControl(
                              icon: provider.cameraEnabled
                                  ? Icons.videocam_rounded
                                  : Icons.videocam_off_rounded,
                              label: 'Camera',
                              active: !provider.cameraEnabled,
                              onPressed: () async {
                                final next = !provider.cameraEnabled;
                                await _session.setCameraEnabled(next);
                                provider.setCameraEnabled(next);
                                setState(() {});
                              },
                            ),
                            _RoundControl(
                              icon: Icons.call_end_rounded,
                              label: 'End',
                              background: const Color(0xFFE53935),
                              onPressed: () => unawaited(_end(provider)),
                            ),
                            _RoundControl(
                              icon: Icons.cameraswitch_rounded,
                              label: 'Flip',
                              onPressed: () async {
                                await _session.switchCamera();
                                if (mounted) {
                                  setState(() {
                                    _frontCamera = !_frontCamera;
                                  });
                                }
                              },
                            ),
                            _RoundControl(
                              icon: provider.speakerOn
                                  ? Icons.volume_up_rounded
                                  : Icons.hearing_rounded,
                              label: 'Speaker',
                              active: provider.speakerOn,
                              onPressed: () async {
                                final next = !provider.speakerOn;
                                await _session.setSpeaker(next);
                                provider.setSpeaker(next);
                              },
                            ),
                          ],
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
                color: const Color(0xFF1A3D32),
                child: Center(
                  child: Icon(
                    Icons.videocam_off_rounded,
                    color: Colors.white70,
                    size: 28.sp,
                  ),
                ),
              ),
      ),
    );
  }
}

class _RoundControl extends StatelessWidget {
  const _RoundControl({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
    this.background,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool active;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final color =
        background ??
        (active ? AppColors.primary : Colors.white.withValues(alpha: 0.14));
    return Column(
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 52.w,
              height: 52.h,
              child: Icon(icon, color: Colors.white, size: 22.sp),
            ),
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: Colors.white70,
            fontSize: 11.sp,
          ),
        ),
      ],
    );
  }
}
