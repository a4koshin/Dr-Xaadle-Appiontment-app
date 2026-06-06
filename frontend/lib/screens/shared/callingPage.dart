import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../app/theme/appColors.dart';
import '../../controllers/callInviteController.dart';
import '../../app/theme/appIcons.dart';
import '../../core/services/callRingtoneService.dart';

class CallingPage extends StatefulWidget {
  const CallingPage({super.key});

  @override
  State<CallingPage> createState() => _CallingPageState();
}

class _CallingPageState extends State<CallingPage>
    with SingleTickerProviderStateMixin {
  final CallInviteController _inviteController =
      Get.find<CallInviteController>();

  late final String _appointmentId;
  late final String _patientId;
  late final String _patientName;

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _parseArguments();
    _inviteController.isCallingPageVisible.value = true;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      CallRingtoneService.play(looping: true);
    });

    ever(_inviteController.triggerJoinAppointmentId, _onCallAccepted);
  }

  void _parseArguments() {
    final args = Get.arguments;
    if (args is Map) {
      _appointmentId = args['appointmentId'] as String? ?? '';
      _patientId = args['patientId'] as String? ?? '';
      _patientName = args['patientName'] as String? ?? 'Patient';
    } else {
      _appointmentId = '';
      _patientId = '';
      _patientName = 'Patient';
    }
  }

  void _onCallAccepted(String? appointmentId) {
    // Navigation to DoctorCallPage is handled by CallInviteController.
    if (!mounted || appointmentId == null || appointmentId != _appointmentId) {
      return;
    }
    CallRingtoneService.stop();
    _inviteController.clearJoinTrigger();
  }

  void _onCancel() {
    CallRingtoneService.stop();
    _inviteController.cancelOutgoingCall();
    Get.back();
  }

  String _patientInitial(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'P';
    return trimmed[0].toUpperCase();
  }

  @override
  void dispose() {
    CallRingtoneService.stop();
    _pulseController.dispose();
    _inviteController.isCallingPageVisible.value = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initial = _patientInitial(_patientName);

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
          child: Column(
            children: [
              const SizedBox(height: 48),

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
                'Calling...',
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
                  _patientName,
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
                'Waiting for patient to answer',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.white.withValues(alpha: 0.5),
                ),
              ),

              const Spacer(),

              Obx(() {
                if (!_inviteController.isWaitingForAccept.value) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Ringing...',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.white.withValues(alpha: 0.55),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 24),

              GestureDetector(
                onTap: _onCancel,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.error.withValues(alpha: 0.45),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        AppIcons.callEnd,
                        color: AppColors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Cancel',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}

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
