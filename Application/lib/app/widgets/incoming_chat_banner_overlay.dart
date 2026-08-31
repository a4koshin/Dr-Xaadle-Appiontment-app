import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../design/app_colors.dart';
import '../design/app_fonts.dart';
import '../design/app_text_styles.dart';
import '../models/incoming_chat_banner.dart';
import '../state/chat_provider.dart';

/// Non-blocking in-app alert for a chat message received while another screen
/// (or a different conversation) is open.
class IncomingChatBannerOverlay extends StatelessWidget {
  const IncomingChatBannerOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final banner = context.watch<ChatProvider>().incomingBanner;
    if (banner == null) {
      return const SizedBox.shrink();
    }

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 0),
          child: Material(
            color: Colors.transparent,
            child: _BannerCard(
              banner: banner,
              onTap: () {
                final appointmentId = banner.appointmentId;
                context.read<ChatProvider>().dismissIncomingBanner();
                AppRouter.goChatConversation(context, appointmentId);
              },
              onDismiss: () {
                context.read<ChatProvider>().dismissIncomingBanner();
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.banner,
    required this.onTap,
    required this.onDismiss,
  });

  final IncomingChatBanner banner;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(banner.messageId),
      direction: DismissDirection.up,
      onDismissed: (_) => onDismiss(),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Ink(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 12.h),
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(12.r),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4.w,
                height: 40.h,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      incomingChatBannerTitle,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primary,
                        fontWeight: AppFonts.medium,
                        fontSize: 11.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      banner.senderName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.textOnSecondary,
                        fontSize: 14.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      banner.preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textOnSecondary,
                        fontSize: 13.sp,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
