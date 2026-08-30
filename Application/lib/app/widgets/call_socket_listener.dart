import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/push_notification_service.dart';
import '../state/auth_provider.dart';
import '../state/call_provider.dart';
import '../state/chat_provider.dart';
import '../widgets/incoming_call_overlay.dart';

/// Connects the socket when the user is logged in and shows incoming-call UI.
class CallSocketListener extends StatefulWidget {
  const CallSocketListener({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<CallSocketListener> createState() => _CallSocketListenerState();
}

class _CallSocketListenerState extends State<CallSocketListener>
    with WidgetsBindingObserver {
  String? _connectedUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) {
      return;
    }
    context.read<ChatProvider>().setAppResumed(
          state == AppLifecycleState.resumed,
        );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSocket();
  }

  void _syncSocket() {
    final authProvider = context.read<AuthProvider>();
    final callProvider = context.read<CallProvider>();
    final chatProvider = context.read<ChatProvider>();
    final pushService = context.read<PushNotificationService>();
    final userId = authProvider.currentUser?.id;
    final role = authProvider.userRole?.value ?? 'PATIENT';

    if (userId == null) {
      if (_connectedUserId != null) {
        callProvider.disconnectSocket();
        chatProvider.disconnectSocket();
        _connectedUserId = null;
      }
      return;
    }

    if (_connectedUserId != userId) {
      callProvider.connectSocket(userId);
      chatProvider.connectSocket(userId, role);
      _connectedUserId = userId;
      unawaited(pushService.registerToken());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        pushService.consumePendingNavigation();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AuthProvider>();
    _syncSocket();

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        const IncomingCallOverlay(),
      ],
    );
  }
}
