import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_iconly_icons.dart';
import '../../design/app_fonts.dart';
import '../../design/app_text_styles.dart';
import '../../models/notification_model.dart';
import '../../state/notification_provider.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import 'patient_formatters.dart';
import '../../../router/app_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().loadNotifications();
    });
  }

  Future<void> _openNotification(
    NotificationProvider provider,
    String notificationId,
    String? appointmentId,
  ) async {
    await provider.markAsRead(notificationId);

    if (!mounted || appointmentId == null) {
      return;
    }

    AppRouter.goAppointment(context, appointmentId);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: topInset),
          Consumer<NotificationProvider>(
            builder: (context, notificationProvider, child) {
              return _NotificationsHeader(
                onMarkAllRead: notificationProvider.unreadCount == 0 ||
                        notificationProvider.isLoading
                    ? null
                    : notificationProvider.markAllAsRead,
              );
            },
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () {
                return context.read<NotificationProvider>().loadNotifications();
              },
              child: Consumer<NotificationProvider>(
                builder: (context, notificationProvider, child) {
                  if (notificationProvider.isLoading &&
                      notificationProvider.notifications.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.only(bottom: bottomInset),
                      children: [
                        SizedBox(height: 120.h),
                        AppLoadingSpinner(
                          message: 'Loading notifications...',
                        ),
                      ],
                    );
                  }

                  if (notificationProvider.notifications.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(20.w, 0.h, 20.w, bottomInset),
                      children: [
                        if (notificationProvider.errorMessage != null)
                          Padding(
                            padding: EdgeInsets.only(bottom: 16.h),
                            child: AppErrorBox(
                              message: notificationProvider.errorMessage!,
                            ),
                          ),
                        SizedBox(height: 80.h),
                        Center(
                          child: Text(
                            'No notifications yet.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, bottomInset),
                    itemCount: notificationProvider.notifications.length,
                    separatorBuilder: (_, _) => SizedBox(height: 12.h),
                    itemBuilder: (context, index) {
                      final notification =
                          notificationProvider.notifications[index];

                      return _NotificationTile(
                        notification: notification,
                        onTap: () {
                          _openNotification(
                            notificationProvider,
                            notification.id,
                            notification.appointmentId,
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationsHeader extends StatelessWidget {
  const _NotificationsHeader({required this.onMarkAllRead});

  final VoidCallback? onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 12.h),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: AppColors.fieldFill,
              borderRadius: BorderRadius.circular(12.r),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(12.r),
                child: SizedBox(
                  width: 40.w,
                  height: 40.h,
                  child: Icon(
                    AppIconly.arrowBack,
                    color: AppColors.secondary,
                    size: 20.sp,
                  ),
                ),
              ),
            ),
          ),
          Text(
            'Notifications',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontSize: 17.sp,
              fontWeight: AppFonts.light,
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onMarkAllRead,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Mark all read',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.primary,
                  fontSize: 13.sp,
                  fontWeight: AppFonts.light,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });

  final NotificationModel notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final timeLabel = notification.createdAt == null
        ? ''
        : formatNotificationRelativeTime(notification.createdAt!);
    final isUnread = !notification.isRead;

    return Material(
      color: isUnread ? AppColors.primaryLight : AppColors.surface,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: isUnread
                  ? AppColors.primary.withValues(alpha: 0.35)
                  : AppColors.border,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _NotificationLogoBox(isUnread: isUnread),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isUnread) ...[
                          Padding(
                            padding: EdgeInsets.only(top: 6.h, right: 6.w),
                            child: Container(
                              width: 8.w,
                              height: 8.h,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                        Expanded(
                          child: Text(
                            notification.title,
                            style: AppTextStyles.label.copyWith(
                              color: isUnread
                                  ? AppColors.secondary
                                  : AppColors.textSecondary,
                              fontWeight:
                                  isUnread ? AppFonts.medium : AppFonts.light,
                              fontSize: 14.sp,
                            ),
                          ),
                        ),
                        if (timeLabel.isNotEmpty) ...[
                          SizedBox(width: 8.w),
                          Text(
                            timeLabel,
                            style: AppTextStyles.caption.copyWith(
                              color: isUnread
                                  ? AppColors.primaryDark
                                  : AppColors.textMuted,
                              fontWeight:
                                  isUnread ? AppFonts.medium : AppFonts.light,
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      notification.body,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isUnread
                            ? AppColors.textSecondary
                            : AppColors.textMuted,
                        fontWeight:
                            isUnread ? AppFonts.medium : AppFonts.light,
                        fontSize: 13.sp,
                        height: 1.4,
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

class _NotificationLogoBox extends StatelessWidget {
  const _NotificationLogoBox({required this.isUnread});

  static const _logoAsset = 'assets/icon/iconSquare.png';

  final bool isUnread;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isUnread ? 1 : 0.55,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12.r),
        child: Image.asset(
          _logoAsset,
          width: 44.w,
          height: 44.h,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
