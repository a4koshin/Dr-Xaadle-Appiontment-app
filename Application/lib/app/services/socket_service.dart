import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/app_config.dart';

typedef SocketEventHandler = void Function(Map<String, dynamic> data);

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

  SocketEventHandler? onNewChatMessage;
  SocketEventHandler? onChatError;

  io.Socket? _chatSocket;
  String? _chatUserId;

  bool get isChatConnected => _chatSocket?.connected ?? false;

  bool get isConnected => _socket?.connected ?? false;

  void connect(String userId) {
    if (_userId == userId && isConnected) {
      return;
    }

    _disconnectCallSocket();
    _userId = userId;

    final socket = io.io(
      AppConfig.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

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

    _socket = socket;
  }

  void connectChat(String userId, String role) {
    if (_chatUserId == userId && isChatConnected) {
      return;
    }

    disconnectChat();
    _chatUserId = userId;

    final chatSocket = io.io(
      '${AppConfig.socketUrl}/chat',
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

    chatSocket.onConnect((_) {
      chatSocket.emit('authenticate', {
        'userId': userId,
        'role': role,
      });
    });

    chatSocket.on('new-message', (data) {
      onNewChatMessage?.call(_asMap(data));
    });

    chatSocket.on('chat-error', (data) {
      onChatError?.call(_asMap(data));
    });

    _chatSocket = chatSocket;
  }

  void joinChatRoom(String appointmentId) {
    _chatSocket?.emit('join-chat', {'appointmentId': appointmentId});
  }

  void leaveChatRoom(String appointmentId) {
    _chatSocket?.emit('leave-chat', {'appointmentId': appointmentId});
  }

  void sendChatMessage(String appointmentId, String message) {
    _chatSocket?.emit('send-message', {
      'appointmentId': appointmentId,
      'message': message,
    });
  }

  void disconnectChat() {
    _chatSocket?.dispose();
    _chatSocket = null;
    _chatUserId = null;
  }

  void disconnect() {
    _disconnectCallSocket();
    disconnectChat();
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
