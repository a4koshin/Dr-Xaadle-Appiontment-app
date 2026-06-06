import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

/// Plays the device default notification sound on Android; iOS uses a looping fallback.
class CallRingtoneService {
  CallRingtoneService._();

  static const MethodChannel _channel = MethodChannel('dr_xaadle/ringtone');
  static Timer? _iosLoopTimer;

  static Future<void> play({bool looping = true}) async {
    await stop();

    if (Platform.isAndroid) {
      await _channel.invokeMethod<void>('wakeForIncomingCall');
      await _channel.invokeMethod<void>(
        'playDefault',
        {'looping': looping},
      );
      return;
    }

    await _playIosFallback(looping);
  }

  static Future<void> _playIosFallback(bool looping) async {
    await FlutterRingtonePlayer().playNotification(
      volume: 1.0,
      looping: false,
    );

    if (!looping) return;

    _iosLoopTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      FlutterRingtonePlayer().playNotification(
        volume: 1.0,
        looping: false,
      );
    });
  }

  static Future<void> stop() async {
    _iosLoopTimer?.cancel();
    _iosLoopTimer = null;

    if (Platform.isAndroid) {
      await _channel.invokeMethod<void>('stop');
    }
  }
}
