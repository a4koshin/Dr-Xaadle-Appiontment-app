import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../data/repositories/authRepository.dart';
import '../../core/storage/appStorage.dart';
import '../../controllers/notificationController.dart';
import '../../controllers/callInviteController.dart';

/// Background FCM handler — must be a top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  await PushNotificationService.handleRemoteMessage(message, fromBackground: true);
}

class PushNotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'dr_xaadle_alerts';
  static const String _channelName = 'Dr. Xaadle Alerts';
  static const String _channelDescription =
      'Appointment updates, calls, and health alerts';

  static const String _callChannelId = 'dr_xaadle_incoming_calls';
  static const String _callChannelName = 'Incoming Calls';
  static const String _callChannelDescription =
      'Incoming video call alerts using your default notification sound';

  /// Fixed id so we can cancel the active incoming-call notification.
  static const int incomingCallNotificationId = 9001;

  static bool _initialized = false;
  static int _notificationId = 0;

  static Future<void> init() async {
    if (_initialized) return;

    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('[Push] Firebase init failed: $e');
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    if (Platform.isAndroid) {
      await Permission.notification.request();
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _localNotifications.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    if (Platform.isAndroid) {
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );

      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _callChannelId,
          _callChannelName,
          description: _callChannelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: false,
          audioAttributesUsage: AudioAttributesUsage.notification,
        ),
      );
    }

    final messaging = FirebaseMessaging.instance;

    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
      criticalAlert: Platform.isIOS,
    );

    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpened);

    messaging.onTokenRefresh.listen((token) => _uploadToken(token));

    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      await handleRemoteMessage(initialMessage);
    }

    _initialized = true;
    debugPrint('[Push] initialized');
  }

  /// Call after the user logs in so the token is tied to their account.
  static Future<void> syncTokenAfterLogin() async {
    if (!_initialized) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await _uploadToken(token);
      }
    } catch (e) {
      debugPrint('[Push] token sync failed: $e');
    }
  }

  static Future<void> _uploadToken(String token) async {
    final loggedIn = await AppStorage.isLoggedIn();
    if (!loggedIn) return;
    try {
      await AuthRepository().updateFcmToken(token);
      debugPrint('[Push] FCM token uploaded');
    } catch (e) {
      debugPrint('[Push] FCM token upload failed: $e');
    }
  }

  static void _onForegroundMessage(RemoteMessage message) {
    handleRemoteMessage(message);
    if (Get.isRegistered<NotificationController>()) {
      Get.find<NotificationController>().fetchNotifications();
    }
  }

  static void _onMessageOpened(RemoteMessage message) {
    debugPrint('[Push] opened from notification: ${message.data}');
    _routeIncomingCallIfNeeded(message.data);
  }

  static void _onNotificationTap(NotificationResponse response) {
    debugPrint('[Push] tapped notification: ${response.payload}');
    if (response.payload == null || response.payload!.isEmpty) return;

    try {
      final data = jsonDecode(response.payload!) as Map<String, dynamic>;
      _routeIncomingCallIfNeeded(data);
    } catch (e) {
      debugPrint('[Push] payload parse failed: $e');
    }
  }

  static void _routeIncomingCallIfNeeded(Map<String, dynamic> data) {
    if (data['type']?.toString() != 'incoming_call') return;
    if (!Get.isRegistered<CallInviteController>()) return;
    Get.find<CallInviteController>().handleIncomingCallPayload(data);
  }

  static Future<void> handleRemoteMessage(
    RemoteMessage message, {
    bool fromBackground = false,
  }) async {
    final type = message.data['type']?.toString();
    if (type == 'incoming_call') {
      await _handleIncomingCallMessage(message.data, fromBackground: fromBackground);
      return;
    }

    await showFromRemoteMessage(message);
  }

  static Future<void> _handleIncomingCallMessage(
    Map<String, dynamic> data, {
    bool fromBackground = false,
  }) async {
    if (!_initialized) return;

    if (fromBackground) {
      final title = data['title']?.toString() ?? 'Incoming Call';
      final body = data['body']?.toString() ??
          '${data['doctorName'] ?? 'Doctor'} is calling you';
      await showIncomingCall(title: title, body: body, payload: data);
      return;
    }

    if (Get.isRegistered<CallInviteController>()) {
      Get.find<CallInviteController>().handleIncomingCallPayload(data);
      return;
    }

    final title = data['title']?.toString() ?? 'Incoming Call';
    final body = data['body']?.toString() ??
        '${data['doctorName'] ?? 'Doctor'} is calling you';
    await showIncomingCall(title: title, body: body, payload: data);
  }

  /// Full-screen incoming call alert — rings on lock screen via call channel.
  static Future<void> showIncomingCall({
    required String title,
    required String body,
    required Map<String, dynamic> payload,
  }) async {
    if (!_initialized) return;

    final encodedPayload = jsonEncode(payload);

    const androidDetails = AndroidNotificationDetails(
      _callChannelId,
      _callChannelName,
      channelDescription: _callChannelDescription,
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.call,
      fullScreenIntent: true,
      ongoing: true,
      autoCancel: false,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      ticker: 'Incoming call',
      audioAttributesUsage: AudioAttributesUsage.notification,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'default',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    await _localNotifications.show(
      incomingCallNotificationId,
      title,
      body,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: encodedPayload,
    );
  }

  static Future<void> cancelIncomingCallNotification() async {
    if (!_initialized) return;
    await _localNotifications.cancel(incomingCallNotificationId);
  }

  /// Show a heads-up notification with sound (works on lock screen via FCM
  /// or locally when the app receives a socket event).
  static Future<void> showAlert({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) return;

    _notificationId = (_notificationId + 1) % 100000;

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      fullScreenIntent: false,
      ticker: 'Dr. Xaadle',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'default',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    await _localNotifications.show(
      _notificationId,
      title,
      body,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: payload,
    );
  }

  static Future<void> showFromRemoteMessage(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();
    if (title == null || body == null) return;

    await showAlert(
      title: title,
      body: body,
      payload: message.data.toString(),
    );
  }
}
