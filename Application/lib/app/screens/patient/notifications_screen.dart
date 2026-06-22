import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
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
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          Consumer<NotificationProvider>(
            builder: (context, notificationProvider, child) {
              if (notificationProvider.unreadCount == 0) {
                return const SizedBox.shrink();
              }

              return TextButton(
                onPressed: notificationProvider.isLoading
                    ? null
                    : () {
                        notificationProvider.markAllAsRead();
                      },
                child: const Text('Mark all read'),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () {
          return context.read<NotificationProvider>().loadNotifications();
        },
        child: Consumer<NotificationProvider>(
          builder: (context, notificationProvider, child) {
            if (notificationProvider.isLoading &&
                notificationProvider.notifications.isEmpty) {
              return const AppLoadingSpinner(
                message: 'Loading notifications...',
              );
            }

            if (notificationProvider.notifications.isEmpty) {
              return ListView(
                children: [
                  if (notificationProvider.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: AppErrorBox(
                        message: notificationProvider.errorMessage!,
                      ),
                    ),
                  const SizedBox(height: 80),
                  Center(
                    child: Text(
                      'No notifications yet.',
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: notificationProvider.notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final notification =
                    notificationProvider.notifications[index];

                return GestureDetector(
                  onTap: () {
                    _openNotification(
                      notificationProvider,
                      notification.id,
                      notification.appointmentId,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: notification.isRead
                          ? AppColors.surface
                          : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notification.title,
                          style: AppTextStyles.label,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          notification.body,
                          style: AppTextStyles.bodySmall,
                        ),
                        if (notification.createdAt != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            formatAppointmentDateTime(notification.createdAt!),
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
