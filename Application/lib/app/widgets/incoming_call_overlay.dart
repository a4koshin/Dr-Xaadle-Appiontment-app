import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/call_provider.dart';
import '../state/doctor_provider.dart';
import '../screens/patient/widgets/doctor_avatar.dart';
import '../../../router/app_router.dart';
import 'incoming_call_ui.dart';

/// Full-screen overlay shown when the doctor rings the patient (Agora video).
class IncomingCallOverlay extends StatelessWidget {
  const IncomingCallOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<CallProvider, DoctorProvider>(
      builder: (context, callProvider, doctorProvider, child) {
        final call = callProvider.incomingCall;
        if (!callProvider.hasIncomingCall || call == null) {
          return const SizedBox.shrink();
        }

        return IncomingCallUi(
          callerName: call.doctorName,
          avatarUrl: doctorAvatarUrl(doctorProvider),
          isVideo: true,
          subtitle: call.appointmentTime.isNotEmpty
              ? call.appointmentTime
              : 'Incoming video call',
          onDecline: callProvider.rejectIncomingCall,
          onAccept: () {
            final appointmentId = call.appointmentId;
            callProvider.acceptIncomingCall();
            AppRouter.goCall(context, appointmentId);
          },
        );
      },
    );
  }
}
