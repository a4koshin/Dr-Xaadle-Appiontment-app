import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const chatAlertSoundChannelName = 'com.kooshin.dr_xaadle/chat_alert';

/// Plays the OS default notification sound once (not a call ringtone).
class ChatAlertSound {
  ChatAlertSound({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(chatAlertSoundChannelName);

  final MethodChannel _channel;

  Future<void> play() async {
    try {
      await _channel.invokeMethod<void>('play');
    } on MissingPluginException {
      await SystemSound.play(SystemSoundType.alert);
    } catch (error) {
      debugPrint('Chat alert sound failed: $error');
    }
  }
}
