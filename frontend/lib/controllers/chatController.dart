import 'package:get/get.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../core/constants/appConstants.dart';

class ChatController extends GetxController {
  IO.Socket? _socket;
  final messages = <Map<String, dynamic>>[].obs;
  final isPanelOpen = false.obs;
  final isConnected = false.obs;

  String? _appointmentId;
  String? _userId;

  void connect(String appointmentId, String userId) {
    if (_appointmentId == appointmentId && _socket?.connected == true) {
      return;
    }

    disconnect();
    _appointmentId = appointmentId;
    _userId = userId;
    messages.clear();

    final base = AppConstants.baseUrl.replaceFirst('/api', '');
    _socket = IO.io(
      '$base/chat',
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    _socket!.onConnect((_) {
      isConnected.value = true;
      _socket!.emit('join-room', {'appointmentId': appointmentId});
    });

    _socket!.on('new-message', (data) {
      if (data is Map) {
        messages.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.connect();
  }

  void sendMessage(String text) {
    if (text.trim().isEmpty ||
        _socket == null ||
        _appointmentId == null ||
        _userId == null) {
      return;
    }

    _socket!.emit('send-message', {
      'appointmentId': _appointmentId,
      'senderId': _userId,
      'message': text.trim(),
    });
  }

  void togglePanel() => isPanelOpen.value = !isPanelOpen.value;

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _appointmentId = null;
    isConnected.value = false;
    isPanelOpen.value = false;
    messages.clear();
  }

  @override
  void onClose() {
    disconnect();
    super.onClose();
  }
}
