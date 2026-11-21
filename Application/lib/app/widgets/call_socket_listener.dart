import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/incoming_call_android.dart';
import '../services/push_notification_service.dart';
import '../services/webrtc_call_controller.dart';
import '../models/incoming_app_notification.dart';
import '../state/appointment_provider.dart';
import '../state/audio_call_provider.dart';
import '../state/audio_call_status.dart';
import '../state/auth_provider.dart';
import '../state/call_provider.dart';
import '../state/chat_provider.dart';
import '../state/doctor_home_provider.dart';
import '../state/notification_provider.dart';
import '../state/patient_home_provider.dart';
import '../utils/webrtc_log.dart';
import '../widgets/active_call_bar.dart';
import '../widgets/incoming_app_notification_overlay.dart';
import '../widgets/incoming_audio_call_overlay.dart';
import '../widgets/incoming_call_overlay.dart';
import '../widgets/incoming_chat_banner_overlay.dart';
import '../../router/app_router.dart';

/// Connects the socket when the user is logged in and shows incoming-call UI.
class CallSocketListener extends StatefulWidget {
  const CallSocketListener({super.key, required this.child});

  final Widget child;

  @override
  State<CallSocketListener> createState() => _CallSocketListenerState();
}

class _CallSocketListenerState extends State<CallSocketListener>
    with WidgetsBindingObserver {
  String? _connectedUserId;
  StreamSubscription<Map<String, dynamic>>? _nativeIncomingSub;
  bool? _lastInCall;
  String? _joiningCallId;
  String? _dismissedNativeCallId;
  String? _overlayRingCallId;
  OverlayEntry? _activeCallBarEntry;
  Offset? _activeCallBarOffset;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (IncomingCallAndroid.isSupported) {
      _nativeIncomingSub = IncomingCallAndroid.events().listen(
        _onNativeIncomingEvent,
      );
      unawaited(IncomingCallAndroid.setForeground(true));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_consumePendingAccept());
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _removeActiveCallBarOverlay();
    unawaited(_nativeIncomingSub?.cancel());
    unawaited(IncomingCallAndroid.setForeground(false));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) {
      return;
    }
    final resumed = state == AppLifecycleState.resumed;
    context.read<ChatProvider>().setAppResumed(resumed);
    context.read<NotificationProvider>().setAppResumed(resumed);
    unawaited(IncomingCallAndroid.setForeground(resumed));
    if (resumed) {
      // Android: the Flutter overlay takes over when the app is visible.
      // iOS: CallKit must stay up while the app is backgrounded or locked.
      if (IncomingCallAndroid.isAndroid) {
        final call = context.read<AudioCallProvider>();
        if (call.hasIncomingCall) {
          unawaited(
            IncomingCallAndroid.handoffToOverlay(
              callId: call.activeCall?.callId,
            ),
          );
        }
      }
      unawaited(_consumePendingAccept());
      unawaited(_registerVoipToken());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSocket();
  }

  void _syncSocket() {
    final authProvider = context.read<AuthProvider>();
    final pushService = context.read<PushNotificationService>();
    final userId = authProvider.currentUser?.id;
    final role = authProvider.userRole?.value ?? 'PATIENT';

    // Never notifyProviders during didChangeDependencies/build — defer.
    if (userId == null) {
      if (_connectedUserId != null) {
        final previousUserId = _connectedUserId;
        _connectedUserId = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _connectedUserId != null) {
            return;
          }
          // Only disconnect if we still have no logged-in user.
          if (context.read<AuthProvider>().currentUser?.id != null) {
            return;
          }
          if (previousUserId == null) {
            return;
          }
          context.read<CallProvider>().disconnectSocket();
          context.read<AudioCallProvider>().disconnect();
          context.read<ChatProvider>().disconnectSocket();
          context.read<AppointmentProvider>().clearLocalState();
          context.read<PatientHomeProvider>().clearLocalState();
        });
      }
      return;
    }

    if (_connectedUserId != userId) {
      _connectedUserId = userId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        if (context.read<AuthProvider>().currentUser?.id != userId) {
          return;
        }
        context.read<CallProvider>().connectSocket(userId);
        context.read<ChatProvider>().connectSocket(userId, role);
        context.read<AudioCallProvider>().connect(userId);
        final notificationProvider = context.read<NotificationProvider>();
        notificationProvider.onLiveNotification = _onLiveAppNotification;
        unawaited(notificationProvider.loadNotifications());
        unawaited(pushService.registerToken());
        unawaited(_registerVoipToken());
        unawaited(_consumePendingAccept());
        context.read<PushNotificationService>().consumePendingNavigation();
      });
      return;
    }
  }

  void _onLiveAppNotification(IncomingAppNotification notification) {
    if (!mounted) {
      return;
    }
    final role = context.read<AuthProvider>().userRole?.value;
    unawaited(context.read<AppointmentProvider>().loadMyAppointments());
    if (role == 'DOCTOR') {
      unawaited(context.read<DoctorHomeProvider>().loadHome());
      if (notification.type == 'NEW_APPOINTMENT') {
        unawaited(context.read<AppointmentProvider>().loadPendingAppointments());
      }
      return;
    }
    unawaited(context.read<PatientHomeProvider>().loadHome());
    final appointmentId = notification.appointmentId;
    if (appointmentId != null && appointmentId.isNotEmpty) {
      unawaited(
        context.read<AppointmentProvider>().loadAppointmentById(appointmentId),
      );
    }
  }

  Future<void> _registerVoipToken([String? token]) async {
    if (!IncomingCallAndroid.isIOS || !mounted) {
      return;
    }
    if (context.read<AuthProvider>().currentUser == null) {
      return;
    }
    final voipToken = token ?? await IncomingCallAndroid.getVoipToken();
    if (voipToken == null || voipToken.isEmpty || !mounted) {
      return;
    }
    if (context.read<AuthProvider>().currentUser == null) {
      return;
    }
    try {
      await context.read<AuthService>().updateVoipToken(voipToken);
    } catch (error) {
      debugPrint('VoIP token upload failed: $error');
    }
  }

  void _onNativeIncomingEvent(Map<String, dynamic> event) {
    if (!mounted) {
      return;
    }
    final type = normalizeIncomingCallEvent(event['event'] as String?);
    if (type == 'voipToken') {
      final token = event['token'] as String?;
      if (token == null || token.isEmpty) {
        if (context.read<AuthProvider>().currentUser != null) {
          unawaited(context.read<AuthService>().unregisterVoipToken());
        }
        return;
      }
      unawaited(_registerVoipToken(token));
      return;
    }
    final payload = IncomingCallPayload.fromMap(event);
    final provider = context.read<AudioCallProvider>();
    final callId = payload.callId.isNotEmpty
        ? payload.callId
        : event['callId'] as String? ?? '';
    if (type == 'ended' &&
        callId.isNotEmpty &&
        provider.activeCall?.callId == callId) {
      if (provider.isInActiveCall) {
        provider.hangUp();
      } else if (provider.hasIncomingCall) {
        provider.reset();
      }
      return;
    }
    if (!payload.isValid) {
      return;
    }
    if (type == 'incoming') {
      if (!provider.isInActiveCall) {
        provider.applyIncomingFromNative(payload);
      }
      return;
    }
    if (type == 'accepted') {
      unawaited(_joinAccepted(provider, payload));
      return;
    }
    if (type == 'rejected' && provider.activeCall?.callId == payload.callId) {
      if (provider.status == AudioCallStatus.ringing) {
        provider.rejectIncoming();
      } else {
        provider.reset();
      }
    }
  }

  Future<void> _consumePendingAccept() async {
    final payload = await IncomingCallAndroid.consumePendingAccept();
    if (payload == null || !mounted) {
      return;
    }
    await _joinAccepted(context.read<AudioCallProvider>(), payload);
  }

  Future<void> _joinAccepted(
    AudioCallProvider provider,
    IncomingCallPayload payload,
  ) async {
    if (_joiningCallId == payload.callId ||
        (provider.activeCall?.callId == payload.callId &&
            provider.isInActiveCall)) {
      return;
    }
    _joiningCallId = payload.callId;
    provider.applyIncomingFromNative(payload);
    webrtcLog('native accept starting WebRTC', callId: payload.callId);
    provider.acceptIncomingFromNative();
    if (!mounted) {
      return;
    }
    if (payload.isVideo) {
      AppRouter.goVideoCall(null, peerName: payload.callerName);
    } else {
      AppRouter.goAudioCall(null, peerName: payload.callerName);
    }
  }

  void _syncIncomingRingtone(AudioCallProvider provider) {
    if (!IncomingCallAndroid.isSupported) {
      return;
    }
    if (!provider.hasIncomingCall) {
      _overlayRingCallId = null;
      return;
    }
    final call = provider.activeCall;
    if (call == null || _overlayRingCallId == call.callId) {
      return;
    }
    _overlayRingCallId = call.callId;
    unawaited(
      IncomingCallAndroid.ensureIncomingRing(
        IncomingCallPayload(
          callId: call.callId,
          callerId: call.callerId,
          callerName: provider.peerName ?? call.callerName ?? 'Dr Xaadle',
          callType: provider.callType,
          receiverId: call.receiverId,
          appointmentId: call.appointmentId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AuthProvider>();
    final callProvider = context.watch<AudioCallProvider>();
    final webrtcController = context.watch<WebrtcCallController>();
    _syncSocket();
    if (_lastInCall != callProvider.isInActiveCall) {
      _lastInCall = callProvider.isInActiveCall;
      unawaited(IncomingCallAndroid.setInCall(callProvider.isInActiveCall));
    }
    if (callProvider.status == AudioCallStatus.idle ||
        isAudioCallTerminal(callProvider.status)) {
      _joiningCallId = null;
    }
    if (isAudioCallTerminal(callProvider.status)) {
      final callId = callProvider.activeCall?.callId;
      if (callId != null && _dismissedNativeCallId != callId) {
        _dismissedNativeCallId = callId;
        unawaited(IncomingCallAndroid.dismiss(callId: callId));
      }
      if (callProvider.callUiMinimized &&
          webrtcController.session.isReady &&
          !webrtcController.ending) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted || webrtcController.ending) {
            return;
          }
          unawaited(webrtcController.disposeSession());
          _removeActiveCallBarOverlay();
        });
      }
    } else if (callProvider.status == AudioCallStatus.idle) {
      _dismissedNativeCallId = null;
    }
    _syncIncomingRingtone(callProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _syncActiveCallBarOverlay(callProvider);
    });

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        const IncomingChatBannerOverlay(),
        const IncomingAppNotificationOverlay(),
        const IncomingCallOverlay(),
        const IncomingAudioCallOverlay(),
      ],
    );
  }

  void _syncActiveCallBarOverlay(AudioCallProvider callProvider) {
    final shouldShow = callProvider.isInActiveCall &&
        callProvider.callUiMinimized &&
        !callProvider.hasIncomingCall;

    if (!shouldShow) {
      _removeActiveCallBarOverlay();
      return;
    }

    final overlay = AppRouter.navigatorKey.currentState?.overlay;
    if (overlay == null) {
      return;
    }

    if (_activeCallBarEntry == null) {
      _activeCallBarEntry = OverlayEntry(
        builder: (context) {
          return DraggableActiveCallBarOverlay(
            initialOffset: _activeCallBarOffset,
            onOffsetChanged: (offset) => _activeCallBarOffset = offset,
          );
        },
      );
      overlay.insert(_activeCallBarEntry!);
      return;
    }

    _activeCallBarEntry!.markNeedsBuild();
  }

  void _removeActiveCallBarOverlay() {
    final entry = _activeCallBarEntry;
    if (entry == null) {
      return;
    }
    entry.remove();
    entry.dispose();
    _activeCallBarEntry = null;
    _activeCallBarOffset = null;
  }
}
