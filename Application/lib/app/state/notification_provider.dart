import 'dart:async';

import 'package:flutter/material.dart';

import '../models/incoming_app_notification.dart';
import '../models/notification_model.dart';
import '../services/chat_alert_sound.dart';
import '../services/notification_service.dart';
import '../services/socket_service.dart';
import 'provider_error_helper.dart';

/// Holds notifications list, unread count, and live in-app banner alerts.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({
    required this.notificationService,
    required this.socketService,
    ChatAlertSound? alertSound,
  }) : alertSound = alertSound ?? ChatAlertSound() {
    _wireSocketHandlers();
  }

  final NotificationService notificationService;
  final SocketService socketService;
  final ChatAlertSound alertSound;

  List<NotificationModel> notifications = [];
  bool isLoading = false;
  String? errorMessage;
  bool isAppResumed = true;
  IncomingAppNotification? incomingBanner;

  /// Optional hook so shells can refresh home / appointments on live events.
  void Function(IncomingAppNotification notification)? onLiveNotification;

  Timer? _bannerTimer;
  DateTime? _lastBannerSoundAt;
  final Set<String> _processedKeys = {};

  void clearError() {
    if (errorMessage == null) {
      return;
    }
    errorMessage = null;
    notifyListeners();
  }

  int get unreadCount {
    var count = 0;
    for (final notification in notifications) {
      if (!notification.isRead) {
        count = count + 1;
      }
    }
    return count;
  }

  void setAppResumed(bool value) {
    isAppResumed = value;
  }

  void dismissIncomingBanner() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
    if (incomingBanner == null) {
      return;
    }
    incomingBanner = null;
    notifyListeners();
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

      for (var i = 0; i < notifications.length; i++) {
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

  void _wireSocketHandlers() {
    socketService.onNotificationNew = _handleNotificationNew;
    socketService.onAppointmentApproved = (data) {
      _handleLegacyEvent('APPOINTMENT_APPROVED', data);
    };
    socketService.onAppointmentDeclined = (data) {
      _handleLegacyEvent(
        'APPOINTMENT_DECLINED',
        data,
        message: data['message'] as String?,
      );
    };
    socketService.onAppointmentCancelled = (data) {
      _handleLegacyEvent('APPOINTMENT_CANCELLED', data);
    };
    socketService.onAppointmentRescheduled = (data) {
      _handleLegacyEvent('APPOINTMENT_RESCHEDULED', data);
    };
    socketService.onAppointmentNew = (data) {
      _handleLegacyEvent(
        'NEW_APPOINTMENT',
        data,
        patientName: data['patientName'] as String?,
      );
    };
    socketService.onPrescriptionReady = (data) {
      _handleLegacyEvent('PRESCRIPTION_READY', data);
    };
    socketService.onPaymentConfirmed = (data) {
      _handleLegacyEvent('PAYMENT_CONFIRMED', data);
    };
    socketService.onPaymentRefunded = (data) {
      _handleLegacyEvent('PAYMENT_REFUNDED', data);
    };
  }

  void _handleNotificationNew(Map<String, dynamic> data) {
    final type = (data['type'] as String?)?.trim();
    if (type == null || type.isEmpty) {
      return;
    }
    final appointmentId = data['appointmentId'] as String?;
    final notificationId = data['id'] as String?;
    final title =
        (data['title'] as String?)?.trim().isNotEmpty == true
            ? (data['title'] as String).trim()
            : liveNotificationTitleForType(type);
    final body =
        (data['body'] as String?)?.trim().isNotEmpty == true
            ? (data['body'] as String).trim()
            : liveNotificationBodyForType(type);
    _presentLiveNotification(
      IncomingAppNotification(
        key: notificationId ?? '$type:${appointmentId ?? ''}:${data['createdAt'] ?? ''}',
        title: title,
        body: body,
        type: type,
        appointmentId: appointmentId,
        notificationId: notificationId,
      ),
      seedListItem: notificationId != null,
      raw: data,
    );
  }

  void _handleLegacyEvent(
    String type,
    Map<String, dynamic> data, {
    String? message,
    String? patientName,
  }) {
    final appointmentId = data['appointmentId'] as String?;
    final key = '$type:${appointmentId ?? ''}:${data['scheduledAt'] ?? data['prescriptionId'] ?? ''}';
    _presentLiveNotification(
      IncomingAppNotification(
        key: key,
        title: liveNotificationTitleForType(type),
        body: liveNotificationBodyForType(
          type,
          message: message,
          scheduledAt: data['scheduledAt'] as String?,
          patientName: patientName,
        ),
        type: type,
        appointmentId: appointmentId,
      ),
      seedListItem: false,
      raw: data,
    );
  }

  void _presentLiveNotification(
    IncomingAppNotification notification, {
    required bool seedListItem,
    required Map<String, dynamic> raw,
  }) {
    final dedupeKey = notification.appointmentId == null ||
            notification.appointmentId!.isEmpty
        ? notification.key
        : '${notification.type}:${notification.appointmentId}';
    // Prefer a stable type+appointment dedupe so legacy + notification:new
    // from the same action do not double-banner.
    if (!_claimEvent(notification.key, dedupeKey)) {
      return;
    }

    if (seedListItem) {
      final id = notification.notificationId;
      if (id != null && id.isNotEmpty) {
        final already = notifications.any((item) => item.id == id);
        if (!already) {
          notifications = [
            NotificationModel(
              id: id,
              userId: raw['userId'] as String? ?? '',
              title: notification.title,
              body: notification.body,
              isRead: false,
              appointmentId: notification.appointmentId,
              createdAt: DateTime.tryParse(raw['createdAt'] as String? ?? '') ??
                  DateTime.now(),
            ),
            ...notifications,
          ];
        }
      }
    } else {
      // Legacy socket events: refresh list so the notifications screen stays live.
      unawaited(loadNotifications());
    }

    if (isAppResumed) {
      incomingBanner = notification;
      notifyListeners();
      _armBannerDismiss();
      _playBannerSound();
    } else {
      notifyListeners();
    }

    onLiveNotification?.call(notification);
  }

  bool _claimEvent(String primaryKey, String dedupeKey) {
    final keys = <String>{
      if (primaryKey.isNotEmpty) primaryKey,
      if (dedupeKey.isNotEmpty) dedupeKey,
    };
    if (keys.isEmpty) {
      return true;
    }
    for (final key in keys) {
      if (_processedKeys.contains(key)) {
        return false;
      }
    }
    _processedKeys.addAll(keys);
    if (_processedKeys.length > 200) {
      _processedKeys.clear();
    }
    return true;
  }

  void _armBannerDismiss() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 5), dismissIncomingBanner);
  }

  void _playBannerSound() {
    final now = DateTime.now();
    if (_lastBannerSoundAt != null &&
        now.difference(_lastBannerSoundAt!) <
            const Duration(milliseconds: 800)) {
      return;
    }
    _lastBannerSoundAt = now;
    unawaited(alertSound.play());
  }
}
