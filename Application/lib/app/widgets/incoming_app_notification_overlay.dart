import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../design/app_colors.dart';
import '../design/app_fonts.dart';
import '../design/app_text_styles.dart';
import '../models/incoming_app_notification.dart';
import '../state/notification_provider.dart';

/// Non-blocking in-app alert for appointment / prescription / payment updates.
class IncomingAppNotificationOverlay extends StatelessWidget {
  const IncomingAppNotificationOverlay({super.key});

  void _open(BuildContext context, IncomingAppNotification banner) {
    context.read<NotificationProvider>().dismissIncomingBanner();
    final appointmentId = banner.appointmentId;

    switch (banner.type) {
      case 'PRESCRIPTION_READY':
        if (appointmentId != null && appointmentId.isNotEmpty) {
          AppRouter.goPrescription(context, appointmentId);
          return;
        }
        AppRouter.goPrescriptions(context);
        return;
      case 'NEW_APPOINTMENT':
        AppRouter.goDoctorHome(context);
        return;
      default:
        if (appointmentId != null && appointmentId.isNotEmpty) {
          AppRouter.goAppointment(context, appointmentId);
          return;
        }
        AppRouter.goNotifications(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final banner = context.watch<NotificationProvider>().incomingBanner;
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
            child: Dismissible(
              key: ValueKey(banner.key),
              direction: DismissDirection.up,
              onDismissed: (_) {
                context.read<NotificationProvider>().dismissIncomingBanner();
              },
              child: InkWell(
                onTap: () => _open(context, banner),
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
                              'Update',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.primary,
                                fontWeight: AppFonts.medium,
                                fontSize: 11.sp,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              banner.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.label.copyWith(
                                color: AppColors.textOnSecondary,
                                fontSize: 14.sp,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              banner.body,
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
            ),
          ),
        ),
      ),
    );
  }
}
