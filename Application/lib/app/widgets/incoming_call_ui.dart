import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../design/app_colors.dart';
import 'call_ui.dart';

/// Branded full-screen incoming call surface shared by audio, video, and Agora flows.
class IncomingCallUi extends StatelessWidget {
  const IncomingCallUi({
    super.key,
    required this.callerName,
    required this.isVideo,
    required this.onDecline,
    required this.onAccept,
    this.avatarUrl,
    this.subtitle,
  });

  final String callerName;
  final String? avatarUrl;
  final bool isVideo;
  final String? subtitle;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final label = isVideo ? 'Incoming video call' : 'Incoming audio call';

    return Material(
      color: AppColors.secondary,
      child: CallScreenShell(
        body: Column(
          children: [
            const Spacer(flex: 2),
            CallPeerHeader(
              name: callerName,
              avatarUrl: avatarUrl,
              isVideo: isVideo,
              subtitle: subtitle ?? label,
            ),
            const Spacer(flex: 3),
            IncomingCallActions(
              isVideo: isVideo,
              onDecline: onDecline,
              onAccept: onAccept,
            ),
            SizedBox(height: 12.h),
          ],
        ),
      ),
    );
  }
}
