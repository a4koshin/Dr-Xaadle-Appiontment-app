import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import '../models/appointment_model.dart';
import '../state/call_provider.dart';
import '../state/call_status.dart';
import '../../../router/app_router.dart';
import '../screens/patient/widgets/doctor_avatar.dart';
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
              callProvider.cancelOutgoingCall();
            }
          },
          child: AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.r),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DoctorAvatar(
                  name: patientName,
                  imageUrl: widget.appointment.patient?.avatarUrl,
                  size: 64.sp,
                  backgroundColor: AppColors.primary,
                ),
                SizedBox(height: 16.h),
                SizedBox(
                  width: 28.w,
                  height: 28.h,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Calling $patientName',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.heading3,
                ),
                SizedBox(height: 8.h),
                Text(
                  'Waiting for the patient to join…',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  callProvider.cancelOutgoingCall();
                  Navigator.of(context).pop();
                },
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      },
    );
  }
}
