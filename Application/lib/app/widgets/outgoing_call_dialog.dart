import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import '../models/appointment_model.dart';
import '../state/call_provider.dart';
import '../state/call_status.dart';
import '../../../router/app_router.dart';
import 'call_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Modal shown while the doctor waits for the patient to answer.
class OutgoingCallDialog extends StatefulWidget {
  const OutgoingCallDialog({
    super.key,
    required this.appointment,
    required this.doctorName,
  });

  final AppointmentModel appointment;
  final String doctorName;

  @override
  State<OutgoingCallDialog> createState() => _OutgoingCallDialogState();
}

class _OutgoingCallDialogState extends State<OutgoingCallDialog> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final callProvider = context.read<CallProvider>();
      callProvider.initiateOutgoingCall(
        appointmentIdValue: widget.appointment.id,
        patientId: widget.appointment.patientId,
        doctorName: widget.doctorName,
        appointmentTime: _formatTime(widget.appointment.scheduledAt),
      );
    });
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  void _maybeNavigateToCall(CallProvider callProvider) {
    if (_navigated) {
      return;
    }

    if (callProvider.callStatus == CallStatus.active &&
        callProvider.appointmentId == widget.appointment.id) {
      _navigated = true;
      Navigator.of(context).pop();
      AppRouter.goCall(context, widget.appointment.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CallProvider>(
      builder: (context, callProvider, child) {
        if (callProvider.errorMessage != null && !_navigated) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) {
              return;
            }
            final message = callProvider.errorMessage!;
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message)),
            );
          });
        } else {
          _maybeNavigateToCall(callProvider);
        }

        final patientName =
            widget.appointment.patient?.fullName.trim().isNotEmpty == true
                ? widget.appointment.patient!.fullName
                : 'Patient';

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              Navigator.of(context).pop();
            }
          },
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: CallUi.backgroundGradient),
              child: Material(
                color: Colors.transparent,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24.w, 20.h, 24.w, 24.h),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          tooltip: 'Minimize',
                          onPressed: () => Navigator.of(context).pop(),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                AppColors.surface.withValues(alpha: 0.12),
                            foregroundColor: AppColors.textOnSecondary,
                          ),
                          icon: Icon(Icons.keyboard_arrow_down_rounded, size: 26.sp),
                        ),
                      ),
                      CallPeerHeader(
                        name: patientName,
                        avatarUrl: widget.appointment.patient?.avatarUrl,
                        isVideo: true,
                        subtitle: 'Calling…',
                        avatarSize: 88.sp,
                      ),
                      SizedBox(height: 20.h),
                      const CallingIndicator(),
                      SizedBox(height: 24.h),
                      TextButton(
                        onPressed: () {
                          callProvider.cancelOutgoingCall();
                          Navigator.of(context).pop();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
                        ),
                        child: Text(
                          'Cancel call',
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
