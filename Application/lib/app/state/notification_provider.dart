import 'package:flutter/material.dart';

import '../models/notification_model.dart';
import '../services/notification_service.dart';
import 'provider_error_helper.dart';

/// Holds notifications list and unread count.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({required this.notificationService});

  final NotificationService notificationService;

  List<NotificationModel> notifications = [];
  bool isLoading = false;
  String? errorMessage;

  void clearError() {
    if (errorMessage == null) {
      return;
    }
    errorMessage = null;
    notifyListeners();
  }

  int get unreadCount {
    int count = 0;
    for (final notification in notifications) {
      if (!notification.isRead) {
        count = count + 1;
      }
    }
    return count;
  }

  Future<bool> loadNotifications() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      notifications = await notificationService.getNotifications();
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorRaw(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> markAllAsRead() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await notificationService.markAllAsRead();

      final updatedList = <NotificationModel>[];
      for (final notification in notifications) {
        updatedList.add(
          NotificationModel(
            id: notification.id,
            userId: notification.userId,
            title: notification.title,
            body: notification.body,
            isRead: true,
            appointmentId: notification.appointmentId,
            createdAt: notification.createdAt,
          ),
        );
      }

      notifications = updatedList;
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> markAsRead(String notificationId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await notificationService.markAsRead(notificationId);

      for (int i = 0; i < notifications.length; i++) {
        if (notifications[i].id == notificationId) {
          final old = notifications[i];
          notifications[i] = NotificationModel(
            id: old.id,
            userId: old.userId,
            title: old.title,
            body: old.body,
            isRead: true,
            appointmentId: old.appointmentId,
            createdAt: old.createdAt,
          );
          break;
        }
      }

      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }
}
