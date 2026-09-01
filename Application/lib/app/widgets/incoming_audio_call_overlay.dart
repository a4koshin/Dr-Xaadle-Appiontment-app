import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/incoming_call_android.dart';
import '../state/audio_call_provider.dart';
import '../../../router/app_router.dart';
import 'incoming_call_ui.dart';

/// Full-screen overlay shown when a WebRTC audio or video call is ringing.
class IncomingAudioCallOverlay extends StatelessWidget {
  const IncomingAudioCallOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AudioCallProvider>(
      builder: (context, callProvider, child) {
        if (!callProvider.hasIncomingCall) {
          return const SizedBox.shrink();
        }

        final name = callProvider.peerName ?? 'Incoming call';

        return IncomingCallUi(
          callerName: name,
          avatarUrl: callProvider.peerAvatarUrl,
          isVideo: callProvider.isVideoCall,
          onDecline: () {
            IncomingCallAndroid.dismiss(
              callId: callProvider.activeCall?.callId,
            );
            callProvider.rejectIncoming();
          },
          onAccept: () {
            if (IncomingCallAndroid.isAndroid) {
              IncomingCallAndroid.dismiss(
                callId: callProvider.activeCall?.callId,
              );
            } else {
              IncomingCallAndroid.answerNative();
            }
            callProvider.acceptIncoming();
            if (callProvider.isVideoCall) {
              AppRouter.goVideoCall(
                null,
                peerName: name,
                peerAvatarUrl: callProvider.peerAvatarUrl,
              );
            } else {
              AppRouter.goAudioCall(
                null,
                peerName: name,
                peerAvatarUrl: callProvider.peerAvatarUrl,
              );
            }
          },
        );
      },
    );
  }
}
