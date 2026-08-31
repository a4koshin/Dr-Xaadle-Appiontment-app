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

/// Full-screen one-to-one audio call.
class AudioCallScreen extends StatefulWidget {
  const AudioCallScreen({super.key, this.peerName, this.peerAvatarUrl});

  final String? peerName;
  final String? peerAvatarUrl;

  @override
  State<AudioCallScreen> createState() => _AudioCallScreenState();
}

class _AudioCallScreenState extends State<AudioCallScreen> {
  final WebrtcAudioSession _session = WebrtcAudioSession();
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
  String? _localError;

  static const _backgroundGradient = RadialGradient(
    center: Alignment(0, -0.15),
    radius: 1.1,
    colors: [Color(0xFF1A3D32), Color(0xFF0F1F1A), Color(0xFF050807)],
    stops: [0.0, 0.55, 1.0],
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _provider = context.read<AudioCallProvider>();
      _provider!.addListener(_onProviderChanged);
      unawaited(_bootstrap());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _provider?.removeListener(_onProviderChanged);
    unawaited(_session.dispose());
    super.dispose();
  }

  void _onProviderChanged() {
    if (!mounted) {
      return;
    }
    unawaited(_pumpSignaling(context.read<AudioCallProvider>()));
  }

  Future<void> _bootstrap() async {
    final granted = await _requestMic();
    if (!granted) {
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
    await provider.ensureIceServers();
    if (!mounted) {
      return;
    }
    await _startSession(provider);
    await _pumpSignaling(provider);
  }

  Future<bool> _requestMic() async {
    final status = await Permission.microphone.request();
    _permissionsDenied = status.isPermanentlyDenied;
    return status.isGranted;
  }

  Future<void> _startSession(AudioCallProvider provider) async {
    if (_starting || _session.isReady) {
      return;
    }
    _starting = true;
    try {
      await _session.start(
        video: false,
        iceServers: provider.iceServers,
        onIceCandidate: (candidate) {
          provider.sendIce({
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          });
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
            provider.notifyFailed('The audio connection failed.');
          }
        },
      );
      await _session.setMuted(provider.muted);
      await _session.setSpeaker(provider.speakerOn);
    } catch (error) {
      provider.notifyFailed('Could not start the microphone.');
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
        extra: {'status': provider.status.name},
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
        extra: {'sdpChars': offerSdp.length},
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

          final name = widget.peerName ?? provider.peerName ?? 'Audio call';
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
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(gradient: _backgroundGradient),
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 28.w,
                    vertical: 24.h,
                  ),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => unawaited(_end(provider)),
                          icon: const Icon(Icons.close, color: Colors.white70),
                        ),
                      ),
                      const Spacer(),
                      DoctorAvatar(
                        name: name,
                        imageUrl: avatar,
                        size: 112.sp,
                        backgroundColor: AppColors.primary,
                      ),
                      SizedBox(height: 24.h),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.heading2.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        subtitle,
                        style: AppTextStyles.body.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                      if (_localError != null) ...[
                        SizedBox(height: 16.h),
                        AppErrorBox(message: _localError!),
                        if (_permissionsDenied)
                          TextButton(
                            onPressed: openAppSettings,
                            child: const Text('Open Settings'),
                          ),
                      ],
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _RoundControl(
                            icon: provider.muted
                                ? Icons.mic_off_rounded
                                : Icons.mic_rounded,
                            label: provider.muted ? 'Unmute' : 'Mute',
                            active: provider.muted,
                            onPressed: () async {
                              final next = !provider.muted;
                              await _session.setMuted(next);
                              provider.setMuted(next);
                            },
                          ),
                          _RoundControl(
                            icon: Icons.call_end_rounded,
                            label: 'End',
                            background: const Color(0xFFE53935),
                            onPressed: () => unawaited(_end(provider)),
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
                      SizedBox(height: 28.h),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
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
              width: 64.w,
              height: 64.h,
              child: Icon(icon, color: Colors.white, size: 28.sp),
            ),
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: Colors.white70),
        ),
      ],
    );
  }
}
