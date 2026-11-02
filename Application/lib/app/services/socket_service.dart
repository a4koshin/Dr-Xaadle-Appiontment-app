import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/app_config.dart';

typedef SocketEventHandler = void Function(Map<String, dynamic> data);
typedef SocketTokenProvider = Future<String?> Function();

/// Manages the Socket.IO connection used for real-time call signaling.
class SocketService {
  io.Socket? _socket;
  String? _userId;

  SocketEventHandler? onIncomingCall;
  SocketEventHandler? onCallAccepted;
  SocketEventHandler? onCallRejected;
  SocketEventHandler? onCallCancelled;
  SocketEventHandler? onCallEnded;
  SocketEventHandler? onCallError;

  SocketEventHandler? onNotificationNew;
  SocketEventHandler? onAppointmentApproved;
  SocketEventHandler? onAppointmentDeclined;
  SocketEventHandler? onAppointmentCancelled;
  SocketEventHandler? onAppointmentRescheduled;
  SocketEventHandler? onAppointmentNew;
  SocketEventHandler? onPrescriptionReady;
  SocketEventHandler? onPaymentConfirmed;
  SocketEventHandler? onPaymentRefunded;

  SocketEventHandler? onNewChatMessage;
  SocketEventHandler? onChatError;
  SocketEventHandler? onChatMessageAck;
  SocketEventHandler? onChatMessageDelivered;
  SocketEventHandler? onChatMessageRead;
  SocketEventHandler? onChatPresence;
  SocketEventHandler? onChatTyping;
  void Function()? onChatConnected;
  void Function()? onChatDisconnected;

  SocketEventHandler? onAudioCallRing;
  SocketEventHandler? onAudioCallAccept;
  SocketEventHandler? onAudioCallReject;
  SocketEventHandler? onAudioCallBusy;
  SocketEventHandler? onAudioCallCancel;
  SocketEventHandler? onAudioCallOffer;
  SocketEventHandler? onAudioCallAnswer;
  SocketEventHandler? onAudioCallIce;
  SocketEventHandler? onAudioCallConnected;
  SocketEventHandler? onAudioCallEnd;
  void Function()? onAudioCallSocketConnected;
  void Function()? onAudioCallSocketDisconnected;

  io.Socket? _chatSocket;
  String? _chatUserId;
  String? _pendingJoinAppointmentId;
  SocketTokenProvider? tokenProvider;

  io.Socket? _audioCallSocket;
  String? _audioCallUserId;

  bool get isChatConnected => _chatSocket?.connected ?? false;

  bool get isAudioCallConnected => _audioCallSocket?.connected ?? false;

  bool get isConnected => _socket?.connected ?? false;

  void connect(String userId) {
    unawaited(_connect(userId));
  }

  Future<void> _connect(String userId) async {
    if (_userId == userId && isConnected) {
      return;
    }

    _disconnectCallSocket();
    _userId = userId;
    final token = await tokenProvider?.call();

    final socket = io.io(
      AppConfig.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableAutoConnect()
          .enableReconnection()
          .setAuth({'token': token ?? ''})
          .build(),
    );

    socket.io.on('reconnect_attempt', (_) async {
      final latest = await tokenProvider?.call();
      if (latest != null && latest.isNotEmpty) {
        socket.auth = {'token': latest};
      }
    });

    socket.onConnect((_) {
      socket.emit('join-user-room', {'userId': userId});
    });

    socket.on('incoming-call', (data) {
      onIncomingCall?.call(_asMap(data));
    });

    socket.on('call-accepted', (data) {
      onCallAccepted?.call(_asMap(data));
    });

    socket.on('call-rejected', (data) {
      onCallRejected?.call(_asMap(data));
    });

    socket.on('call-cancelled', (data) {
      onCallCancelled?.call(_asMap(data));
    });

    socket.on('call-ended', (data) {
      onCallEnded?.call(_asMap(data));
    });

    socket.on('call-error', (data) {
      onCallError?.call(_asMap(data));
    });

    socket.on('notification:new', (data) {
      onNotificationNew?.call(_asMap(data));
    });
    socket.on('appointment:approved', (data) {
      onAppointmentApproved?.call(_asMap(data));
    });
    socket.on('appointment:declined', (data) {
      onAppointmentDeclined?.call(_asMap(data));
    });
    socket.on('appointment:cancelled', (data) {
      onAppointmentCancelled?.call(_asMap(data));
    });
    socket.on('appointment:rescheduled', (data) {
      onAppointmentRescheduled?.call(_asMap(data));
    });
    socket.on('appointment:new', (data) {
      onAppointmentNew?.call(_asMap(data));
    });
    socket.on('prescription:ready', (data) {
      onPrescriptionReady?.call(_asMap(data));
    });
    socket.on('payment:confirmed', (data) {
      onPaymentConfirmed?.call(_asMap(data));
    });
    socket.on('payment:refunded', (data) {
      onPaymentRefunded?.call(_asMap(data));
    });

    _socket = socket;
  }

  Future<void> connectChat(String userId, String _) async {
    if (_chatUserId == userId && isChatConnected) {
      return;
    }

    disconnectChat();
    _chatUserId = userId;
    final token = await tokenProvider?.call();

    final chatSocket = io.io(
      '${AppConfig.socketUrl}/chat',
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableAutoConnect()
          .enableReconnection()
          .setAuth({'token': token ?? ''})
          .build(),
    );

    chatSocket.io.on('reconnect_attempt', (_) async {
      final latest = await tokenProvider?.call();
      if (latest != null && latest.isNotEmpty) {
        chatSocket.auth = {'token': latest};
      }
    });

    chatSocket.onConnect((_) {
      onChatConnected?.call();
      final appointmentId = _pendingJoinAppointmentId;
      if (appointmentId != null && appointmentId.isNotEmpty) {
        chatSocket.emit('join-chat', {'appointmentId': appointmentId});
      }
    });

    chatSocket.onDisconnect((_) {
      onChatDisconnected?.call();
    });

    chatSocket.on('new-message', (data) {
      onNewChatMessage?.call(_asMap(data));
    });

    chatSocket.on('message-ack', (data) {
      onChatMessageAck?.call(_asMap(data));
    });

    chatSocket.on('message-delivered', (data) {
      onChatMessageDelivered?.call(_asMap(data));
    });

    chatSocket.on('message-read', (data) {
      onChatMessageRead?.call(_asMap(data));
    });

    chatSocket.on('presence', (data) {
      onChatPresence?.call(_asMap(data));
    });

    chatSocket.on('typing', (data) {
      onChatTyping?.call(_asMap(data));
    });

    chatSocket.on('chat-error', (data) {
      onChatError?.call(_asMap(data));
    });

    _chatSocket = chatSocket;
  }

  void joinChatRoom(String appointmentId) {
    _pendingJoinAppointmentId = appointmentId;
    _chatSocket?.emit('join-chat', {'appointmentId': appointmentId});
  }

  void leaveChatRoom(String appointmentId) {
    if (_pendingJoinAppointmentId == appointmentId) {
      _pendingJoinAppointmentId = null;
    }
    _chatSocket?.emit('leave-chat', {'appointmentId': appointmentId});
  }

  void sendChatMessage({
    required String appointmentId,
    required String message,
    required String clientMessageId,
    String messageType = 'text',
  }) {
    _chatSocket?.emit('send-message', {
      'appointmentId': appointmentId,
      'message': message,
      'clientMessageId': clientMessageId,
      'messageType': messageType,
    });
  }

  void markChatRead(String appointmentId) {
    _chatSocket?.emit('mark-read', {'appointmentId': appointmentId});
  }

  void ackChatDelivered(List<String> messageIds) {
    if (messageIds.isEmpty) {
      return;
    }
    _chatSocket?.emit('ack-delivered', {'messageIds': messageIds});
  }

  void emitTypingStart(String appointmentId) {
    _chatSocket?.emit('typing:start', {'appointmentId': appointmentId});
  }

  void emitTypingStop(String appointmentId) {
    _chatSocket?.emit('typing:stop', {'appointmentId': appointmentId});
  }

  Future<void> connectAudioCall(String userId) async {
    if (_audioCallUserId == userId && isAudioCallConnected) {
      return;
    }

    disconnectAudioCall();
    _audioCallUserId = userId;
    final token = await tokenProvider?.call();

    final socket = io.io(
      '${AppConfig.socketUrl}/call',
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableForceNew()
          .enableAutoConnect()
          .enableReconnection()
          .setAuth({'token': token ?? ''})
          .build(),
    );

    socket.io.on('reconnect_attempt', (_) async {
      final latest = await tokenProvider?.call();
      if (latest != null && latest.isNotEmpty) {
        socket.auth = {'token': latest};
      }
    });

    socket.onConnect((_) {
      onAudioCallSocketConnected?.call();
    });

    socket.onDisconnect((_) {
      onAudioCallSocketDisconnected?.call();
    });

    socket.on('call:ring', (data) {
      onAudioCallRing?.call(_asMap(data));
    });
    socket.on('call:accept', (data) {
      onAudioCallAccept?.call(_asMap(data));
    });
    socket.on('call:reject', (data) {
      onAudioCallReject?.call(_asMap(data));
    });
    socket.on('call:busy', (data) {
      onAudioCallBusy?.call(_asMap(data));
    });
    socket.on('call:cancel', (data) {
      onAudioCallCancel?.call(_asMap(data));
    });
    socket.on('call:offer', (data) {
      onAudioCallOffer?.call(_asMap(data));
    });
    socket.on('call:answer', (data) {
      onAudioCallAnswer?.call(_asMap(data));
    });
    socket.on('call:ice-candidate', (data) {
      onAudioCallIce?.call(_asMap(data));
    });
    socket.on('call:connected', (data) {
      onAudioCallConnected?.call(_asMap(data));
    });
    socket.on('call:end', (data) {
      onAudioCallEnd?.call(_asMap(data));
    });

    _audioCallSocket = socket;
  }

  void emitAudioCall(String event, Map<String, dynamic> payload) {
    _audioCallSocket?.emit(event, payload);
  }

  void disconnectAudioCall() {
    _audioCallSocket?.dispose();
    _audioCallSocket = null;
    _audioCallUserId = null;
  }

  void disconnectChat() {
    _chatSocket?.dispose();
    _chatSocket = null;
    _chatUserId = null;
    _pendingJoinAppointmentId = null;
  }

  void disconnectCallSocket() {
    _disconnectCallSocket();
  }

  void disconnect() {
    _disconnectCallSocket();
    disconnectChat();
    disconnectAudioCall();
  }

  void _disconnectCallSocket() {
    _socket?.dispose();
    _socket = null;
    _userId = null;
  }

  void emit(String event, Map<String, dynamic> payload) {
    _socket?.emit(event, payload);
  }

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return {};
  }
}
