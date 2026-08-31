package com.kooshin.dr_xaadle

import android.content.Context
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

object ChatAlertSound {
    private const val CHANNEL = "com.kooshin.dr_xaadle/chat_alert"
    private val handler = Handler(Looper.getMainLooper())
    private var ringtone: Ringtone? = null

    fun register(context: Context, engine: FlutterEngine) {
        ChatNotificationChannel.ensure(context)
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "play") {
                    play(context.applicationContext)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun play(context: Context) {
        stop()
        ChatNotificationChannel.ensure(context)
        if (!ChatNotificationChannel.canPlaySound(context)) {
            return
        }
        val uri = ChatNotificationChannel.defaultNotificationSound() ?: return
        val tone = RingtoneManager.getRingtone(context, uri) ?: return
        tone.audioAttributes = ChatNotificationChannel.notificationAudioAttributes()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            tone.isLooping = false
        }
        ringtone = tone
        tone.play()
        handler.postDelayed({ stop() }, 2500)
    }

    private fun stop() {
        handler.removeCallbacksAndMessages(null)
        try {
            ringtone?.stop()
        } catch (_: Exception) {
        }
        ringtone = null
    }
}
