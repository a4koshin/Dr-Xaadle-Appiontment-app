import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../app/theme/appColors.dart';
import '../../controllers/callInviteController.dart';
import '../../app/theme/appIcons.dart';
import '../../core/services/callRingtoneService.dart';

class IncomingCallPage extends StatefulWidget {
  const IncomingCallPage({super.key});

  @override
  State<IncomingCallPage> createState() => _IncomingCallPageState();
}

class _IncomingCallPageState extends State<IncomingCallPage>
    with SingleTickerProviderStateMixin {
  final CallInviteController _inviteController =
      Get.find<CallInviteController>();

  late AnimationController _pulseController;
  Timer? _countdownTimer;
  int _secondsLeft = 30;
  bool _declining = false;

  @override
  void initState() {
    super.initState();
    _inviteController.isIncomingCallPageVisible.value = true;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      CallRingtoneService.play(looping: true);
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        _countdownTimer?.cancel();
        _onDecline();
      }
    });
  }

  Future<void> _onAccept() async {
    if (_declining) return;
    _declining = true;
    _countdownTimer?.cancel();
    CallRingtoneService.stop();
    _inviteController.acceptCall();
  }

  Future<void> _onDecline() async {
    if (_declining) return;
    _declining = true;
    _countdownTimer?.cancel();

    CallRingtoneService.stop();

    final controller = Get.find<CallInviteController>();
    controller.rejectCall();

    // Force dismiss regardless of Get.isDialogOpen (fullscreenDialog is a route)
    if (Get.isDialogOpen == true) {
      Get.back();
    } else if (mounted && Navigator.canPop(context)) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  @override
  void dispose() {
    CallRingtoneService.stop();
    _countdownTimer?.cancel();
    _pulseController.dispose();
    _inviteController.isIncomingCallPageVisible.value = false;
    super.dispose();
  }

  String _doctorInitial(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'D';
    return trimmed[0].toUpperCase();
  }

  String _formatCountdown(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.dark, AppColors.darkAlt],
          ),
        ),
        child: SafeArea(
          child: Obx(() {
            final doctorName = _inviteController.incomingDoctorName.value;
            final initial = _doctorInitial(doctorName);

            return Column(
              children: [
                const SizedBox(height: 48),

                // WhatsApp-style pulsing avatar
                SizedBox(
                  width: 220,
                  height: 220,
                  child: AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          _PulseRing(
                            progress: _pulseController.value,
                            size: 200,
                            color: AppColors.primary,
                          ),
                          _PulseRing(
                            progress: (_pulseController.value + 0.5) % 1.0,
                            size: 200,
                            color: AppColors.primary,
                          ),
                          child!,
                        ],
                      );
                    },
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary,
                        border: Border.all(
                          color: AppColors.white.withValues(alpha: 0.25),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.45),
                            blurRadius: 24,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 38,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                Text(
                  'Incoming call',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    color: AppColors.white.withValues(alpha: 0.65),
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    doctorName.isNotEmpty ? doctorName : 'Doctor',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Dr. Xaadle Consultation',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.white.withValues(alpha: 0.5),
                  ),
                ),

                const Spacer(),

                Text(
                  'Auto decline in ${_formatCountdown(_secondsLeft)}',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.white.withValues(alpha: 0.55),
                  ),
                ),

                const SizedBox(height: 36),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _CallActionButton(
                        label: 'Decline',
                        icon: AppIcons.callEnd,
                        color: AppColors.error,
                        onTap: _onDecline,
                      ),
                      _CallActionButton(
                        label: 'Accept',
                        icon: AppIcons.call,
                        color: AppColors.primary,
                        onTap: _onAccept,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// Expanding ring — WhatsApp-style ripple around the avatar.
class _PulseRing extends StatelessWidget {
  final double progress;
  final double size;
  final Color color;

  const _PulseRing({
    required this.progress,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scale = 0.85 + (progress * 0.35);
    final opacity = (1.0 - progress) * 0.35;

    return Transform.scale(
      scale: scale,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: opacity.clamp(0.0, 1.0)),
            width: 2.5,
          ),
        ),
      ),
    );
  }
}

class _CallActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CallActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.45),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, color: AppColors.white, size: 30),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}
