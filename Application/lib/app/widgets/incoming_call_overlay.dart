import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import '../state/call_provider.dart';
import '../../../router/app_router.dart';

/// Full-screen overlay shown when the doctor rings the patient.
class IncomingCallOverlay extends StatelessWidget {
  const IncomingCallOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<CallProvider>(
      builder: (context, callProvider, child) {
        final call = callProvider.incomingCall;
        if (!callProvider.hasIncomingCall || call == null) {
          return const SizedBox.shrink();
        }

        return Material(
          color: Colors.black.withValues(alpha: 0.92),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              child: Column(
                children: [
                  const Spacer(),
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.videocam_rounded,
                      color: AppColors.primary,
                      size: 44,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Incoming video call',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    call.doctorName,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.heading2.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  if (call.appointmentTime.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      call.appointmentTime,
                      style: AppTextStyles.body.copyWith(
                        color: Colors.white60,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: _CallActionButton(
                          label: 'Decline',
                          backgroundColor: const Color(0xFFE53935),
                          icon: Icons.call_end_rounded,
                          onPressed: callProvider.rejectIncomingCall,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: _CallActionButton(
                          label: 'Accept',
                          backgroundColor: AppColors.primary,
                          icon: Icons.videocam_rounded,
                          onPressed: () {
                            final appointmentId = call.appointmentId;
                            callProvider.acceptIncomingCall();
                            AppRouter.goCall(context, appointmentId);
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
              width: 64,
              height: 64,
              child: Icon(icon, color: Colors.white, size: 28),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: AppTextStyles.label.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}
