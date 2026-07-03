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
                      children: const [
                        SizedBox(height: 120),
                        AppLoadingSpinner(
                          message: 'Loading notifications...',
                        ),
                      ],
                    );
                  }

                  if (notificationProvider.notifications.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset),
                      children: [
                        if (notificationProvider.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: AppErrorBox(
                              message: notificationProvider.errorMessage!,
                            ),
                          ),
                        const SizedBox(height: 80),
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
                    padding: EdgeInsets.fromLTRB(20, 8, 20, bottomInset),
                    itemCount: notificationProvider.notifications.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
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
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: AppColors.fieldFill,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(12),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    AppIconly.arrowBack,
                    color: AppColors.secondary,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          Text(
            'Notifications',
            style: AppTextStyles.heading4.copyWith(
              color: AppColors.secondary,
              fontSize: 17,
              fontWeight: AppFonts.light,
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onMarkAllRead,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Mark all read',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.primary,
                  fontSize: 13,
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
    final visual = _visualForNotification(notification);
    final timeLabel = notification.createdAt == null
        ? ''
        : formatNotificationRelativeTime(notification.createdAt!);
    final isUnread = !notification.isRead;

    return Material(
      color: isUnread ? AppColors.primaryLight : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isUnread
                  ? AppColors.primary.withValues(alpha: 0.35)
                  : AppColors.border,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _NotificationIconBox(
                visual: visual,
                isUnread: isUnread,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isUnread) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 6, right: 6),
                            child: Container(
                              width: 8,
                              height: 8,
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
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (timeLabel.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            timeLabel,
                            style: AppTextStyles.caption.copyWith(
                              color: isUnread
                                  ? AppColors.primaryDark
                                  : AppColors.textMuted,
                              fontWeight:
                                  isUnread ? AppFonts.medium : AppFonts.light,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.body,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isUnread
                            ? AppColors.textSecondary
                            : AppColors.textMuted,
                        fontWeight:
                            isUnread ? AppFonts.medium : AppFonts.light,
                        fontSize: 13,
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

class _NotificationIconBox extends StatelessWidget {
  const _NotificationIconBox({
    required this.visual,
    required this.isUnread,
  });

  final _NotificationVisual visual;
  final bool isUnread;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isUnread ? 1 : 0.55,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: visual.backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: visual.useRxLabel
            ? Text(
                'Rx',
                style: AppTextStyles.label.copyWith(
                  color: visual.iconColor,
                  fontSize: 16,
                  fontWeight: AppFonts.light,
                ),
              )
            : Icon(
                visual.icon,
                color: visual.iconColor,
                size: 22,
              ),
      ),
    );
  }
}

class _NotificationVisual {
  const _NotificationVisual({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    this.useRxLabel = false,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final bool useRxLabel;
}

_NotificationVisual _visualForNotification(NotificationModel notification) {
  final haystack =
      '${notification.title} ${notification.body}'.toLowerCase();

  if (haystack.contains('video') ||
      haystack.contains('call') ||
      haystack.contains('consultation')) {
    return const _NotificationVisual(
      icon: AppIconly.video,
      iconColor: AppColors.primary,
      backgroundColor: AppColors.primaryLight,
    );
  }

  if (haystack.contains('prescription') || haystack.contains('rx')) {
    return const _NotificationVisual(
      icon: AppIconly.prescription,
      iconColor: AppColors.primaryDark,
      backgroundColor: AppColors.primaryLight,
      useRxLabel: true,
    );
  }

  if (haystack.contains('payment') ||
      haystack.contains('evc') ||
      haystack.contains('paid')) {
    return const _NotificationVisual(
      icon: AppIconly.wallet,
      iconColor: AppColors.secondary,
      backgroundColor: AppColors.infoLight,
    );
  }

  if (haystack.contains('lab') ||
      haystack.contains('result') ||
      haystack.contains('hba1c')) {
    return const _NotificationVisual(
      icon: AppIconly.labResults,
      iconColor: AppColors.secondary,
      backgroundColor: AppColors.infoLight,
    );
  }

  return const _NotificationVisual(
    icon: AppIconly.notification,
    iconColor: AppColors.secondary,
    backgroundColor: AppColors.infoLight,
  );
}
