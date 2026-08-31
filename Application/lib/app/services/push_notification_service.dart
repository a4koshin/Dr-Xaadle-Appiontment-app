import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../router/app_router.dart';
import 'auth_service.dart';
import 'chat_alert_sound.dart';

/// Legacy Android channel. Sound is immutable after first create; do not post
/// new chat notifications here.
const androidLegacyAlertsChannelId = 'dr_xaadle_alerts';

/// Versioned chat/message channel that uses the device default notification sound.
const androidMessagesChannelId = 'dr_xaadle_messages_v2';
const androidMessagesChannelName = 'Messages';
const androidMessagesChannelDescription = 'Chat message notifications';
const defaultAndroidNotificationSoundUri =
    'content://settings/system/notification_sound';
const darwinDefaultNotificationSound = 'default';
const safeChatNotificationBody = 'You have a new message.';

String safeChatNotificationTitle({
  required bool fromDoctor,
  String? senderName,
}) {
  if (fromDoctor) {
    return 'New message from Dr Xaadle';
  }
  final parts = senderName?.trim().split(RegExp(r'\s+')) ?? const <String>[];
  if (parts.isEmpty || parts.first.isEmpty) {
    return 'New message';
  }
  return 'New message from ${parts.first}';
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (error) {
    debugPrint('FCM background handler init failed: $error');
  }
}

/// FCM token registration, Android channels, and local chat/alert sounds.
class PushNotificationService {
  PushNotificationService({required this._authService});

  final AuthService _authService;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final ChatAlertSound _chatAlertSound = ChatAlertSound();

  bool firebaseReady = false;
  bool _localReady = false;
  String? _pendingAppointmentId;

  static Future<void> setupFirebaseBackgroundHandler() async {
    if (!_supportsPush) {
      return;
    }
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } catch (error) {
      debugPrint('Firebase not configured yet: $error');
    }
  }

  static bool get _supportsPush {
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  Future<void> initialize() async {
    await _initializeLocalNotifications();
    await _initializeFirebase();
  }

  Future<void> registerToken() async {
    if (!firebaseReady) {
      return;
    }
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await FirebaseMessaging.instance.getAPNSToken();
      }
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) {
        return;
      }
      await _authService.updateFcmToken(
        token,
        platform: defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
      );
    } catch (error) {
      debugPrint('FCM token upload failed: $error');
    }
  }

  Future<void> unregisterToken() async {
    await _authService.unregisterFcmToken();
  }

  Future<void> showChatAlert({
    required String title,
    required String body,
    required String appointmentId,
    String? conversationId,
    String? messageId,
    String? senderId,
    bool soundOnly = false,
  }) async {
    if (soundOnly) {
      await _chatAlertSound.play();
      return;
    }
    await _showLocalNotification(
      title: title,
      body: body,
      payload: jsonEncode({
        'type': 'chat_message',
        'appointmentId': appointmentId,
        'conversationId': ?conversationId,
        'messageId': ?messageId,
        'senderId': ?senderId,
      }),
    );
  }

  void consumePendingNavigation() {
    final appointmentId = _pendingAppointmentId;
    if (appointmentId == null || appointmentId.isEmpty) {
      return;
    }
    _pendingAppointmentId = null;
    _openChat(appointmentId);
  }

  Future<void> _initializeLocalNotifications() async {
    if (_localReady || !_supportsPush) {
      return;
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _localNotifications.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        androidMessagesChannelId,
        androidMessagesChannelName,
        description: androidMessagesChannelDescription,
        importance: Importance.high,
        playSound: true,
        sound: UriAndroidNotificationSound(defaultAndroidNotificationSoundUri),
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
      ),
    );
    await androidPlugin?.requestNotificationsPermission();

    _localReady = true;
  }

  Future<void> _initializeFirebase() async {
    if (!_supportsPush) {
      return;
    }

    try {
      await Firebase.initializeApp();
      firebaseReady = true;
    } catch (error) {
      debugPrint('Firebase initialize skipped: $error');
      return;
    }

    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: false,
          badge: true,
          sound: false,
        );

    FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
      try {
        await _authService.updateFcmToken(
          token,
          platform: defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
        );
      } catch (error) {
        debugPrint('FCM token refresh upload failed: $error');
      }
    });

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);

    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      _handleNotificationData(initial.data, deferIfNavigatorMissing: true);
    }
  }

  void _onForegroundMessage(RemoteMessage message) {
    final type = message.data['type'];
    if (type == 'chat_message' || type == 'incoming_call') {
      return;
    }

    final title = message.notification?.title ?? message.data['title'];
    final body = message.notification?.body ?? message.data['body'];
    if (title == null || body == null) {
      return;
    }

    unawaited(
      _showLocalNotification(
        title: title,
        body: body,
        payload: jsonEncode(message.data),
      ),
    );
  }

  void _onMessageOpenedApp(RemoteMessage message) {
    _handleNotificationData(message.data);
  }

  void _onLocalNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) {
      return;
    }
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) {
        _handleNotificationData(decoded);
      }
    } catch (error) {
      debugPrint('Notification payload parse failed: $error');
    }
  }

  void _handleNotificationData(
    Map<String, dynamic> data, {
    bool deferIfNavigatorMissing = false,
  }) {
    if (data['type'] == 'incoming_call') {
      return;
    }
    if (data['type'] != null && data['type'] != 'chat_message') {
      return;
    }
    final appointmentId = data['appointmentId'] as String?;
    if (appointmentId == null || appointmentId.isEmpty) {
      return;
    }
    if (deferIfNavigatorMissing &&
        AppRouter.navigatorKey.currentState == null) {
      _pendingAppointmentId = appointmentId;
      return;
    }
    _openChat(appointmentId);
  }

  void _openChat(String appointmentId) {
    final navigator = AppRouter.navigatorKey.currentState;
    if (navigator == null) {
      _pendingAppointmentId = appointmentId;
      return;
    }
    navigator.pushNamed(AppRoutes.chatConversation(appointmentId));
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    required String payload,
  }) async {
    if (!_localReady) {
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      androidMessagesChannelId,
      androidMessagesChannelName,
      channelDescription: androidMessagesChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      sound: UriAndroidNotificationSound(defaultAndroidNotificationSoundUri),
      enableVibration: true,
      category: AndroidNotificationCategory.message,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentSound: true,
      presentBadge: true,
      sound: darwinDefaultNotificationSound,
    );

    final id = payload.hashCode & 0x7fffffff;
    await _localNotifications.show(
      id,
      title,
      body,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: payload,
    );
  }
}
