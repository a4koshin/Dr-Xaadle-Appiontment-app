import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../design/app_colors.dart';
import '../design/app_text_styles.dart';
import '../models/audio_call_model.dart';
import '../services/webrtc_call_controller.dart';
import '../state/audio_call_provider.dart';
import '../state/audio_call_status.dart';

/// Full-screen overlay host that positions [ActiveCallBar] and allows dragging.
class DraggableActiveCallBarOverlay extends StatefulWidget {
  const DraggableActiveCallBarOverlay({
    super.key,
    this.initialOffset,
    this.onOffsetChanged,
  });

  final Offset? initialOffset;
  final ValueChanged<Offset>? onOffsetChanged;

  @override
  State<DraggableActiveCallBarOverlay> createState() =>
      _DraggableActiveCallBarOverlayState();
}

class _DraggableActiveCallBarOverlayState
    extends State<DraggableActiveCallBarOverlay> {
  final GlobalKey _barKey = GlobalKey();
  Offset? _offset;

  double _safeClamp(double value, double min, double max) {
    if (min > max) {
      return min;
    }
    return value.clamp(min, max);
  }

  @override
  void initState() {
    super.initState();
    _offset = widget.initialOffset;
  }

  @override
  void didUpdateWidget(DraggableActiveCallBarOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialOffset != null && _offset == null) {
      _offset = widget.initialOffset;
    }
  }

  void _applyDrag(DragUpdateDetails details) {
    final box = _barKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      return;
    }

    final media = MediaQuery.of(context);
    final screen = media.size;
    final padding = media.padding;
    final barSize = box.size;
    final horizontalMargin = 16.w;
    final verticalMargin = 8.h;

    final current = _offset ?? _defaultOffset(screen, barSize, padding);
    final next = Offset(
      current.dx + details.delta.dx,
      current.dy + details.delta.dy,
    );

    final clamped = Offset(
      _safeClamp(
        next.dx,
        horizontalMargin,
        screen.width - barSize.width - horizontalMargin,
      ),
      _safeClamp(
        next.dy,
        padding.top + verticalMargin,
        screen.height - padding.bottom - barSize.height - verticalMargin,
      ),
    );

    setState(() => _offset = clamped);
    widget.onOffsetChanged?.call(clamped);
  }

  Offset _defaultOffset(Size screen, Size barSize, EdgeInsets padding) {
    return Offset(
      16.w,
      screen.height - padding.bottom - 16.h - barSize.height,
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final padding = media.padding;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: _offset?.dx ?? 16.w,
          top: _offset?.dy,
          bottom: _offset == null ? padding.bottom + 16.h : null,
          width: screen.width - 32.w,
          child: ActiveCallBar(
            key: _barKey,
            onDragUpdate: _applyDrag,
          ),
        ),
      ],
    );
  }
}

/// Floating bar shown when a WebRTC call is minimized so the user can return.
class ActiveCallBar extends StatelessWidget {
  const ActiveCallBar({
    super.key,
    this.onDragUpdate,
  });

  final GestureDragUpdateCallback? onDragUpdate;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudioCallProvider>();
    final controller = context.watch<WebrtcCallController>();

    final name = provider.peerName ?? 'Call';
    final statusText = provider.status == AudioCallStatus.connected
        ? formatAudioCallDuration(controller.elapsed)
        : audioCallStatusLabel(provider.status);

    void openCall() {
      provider.setCallUiMinimized(false);
      if (provider.isVideoCall) {
        AppRouter.goVideoCall(
          null,
          peerName: name,
          peerAvatarUrl: provider.peerAvatarUrl,
        );
      } else {
        AppRouter.goAudioCall(
          null,
          peerName: name,
          peerAvatarUrl: provider.peerAvatarUrl,
        );
      }
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.45),
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16.r),
        child: Row(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: onDragUpdate,
              child: Padding(
                padding: EdgeInsets.fromLTRB(10.w, 12.h, 4.w, 12.h),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  color: AppColors.heroMuted,
                  size: 22.sp,
                ),
              ),
            ),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(16.r),
                onTap: openCall,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  child: Row(
                    children: [
                      Container(
                        width: 40.w,
                        height: 40.w,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          provider.isVideoCall
                              ? Icons.videocam_rounded
                              : Icons.call_rounded,
                          color: AppColors.primary,
                          size: 20.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.label.copyWith(
                                color: AppColors.textOnSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              statusText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.heroMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () =>
                  context.read<WebrtcCallController>().endCall(provider),
              child: Padding(
                padding: EdgeInsets.fromLTRB(8.w, 12.h, 16.w, 12.h),
                child: Icon(
                  Icons.call_end_rounded,
                  color: AppColors.error,
                  size: 22.sp,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
