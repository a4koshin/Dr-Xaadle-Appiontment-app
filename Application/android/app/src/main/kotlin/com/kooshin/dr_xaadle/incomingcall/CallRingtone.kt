package com.kooshin.dr_xaadle.incomingcall

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/**
 * Single looping player for the device default call ringtone.
 * Used by the native incoming-call service and the in-app overlay so
 * audio and video calls never start two ringtone instances.
 */
object CallRingtone {
    private var ringtone: Ringtone? = null
    @Volatile
    private var playing = false

    @Synchronized
    fun start(context: Context) {
        if (playing) {
            return
        }
        val app = context.applicationContext
        val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE) ?: return
        val tone = RingtoneManager.getRingtone(app, uri) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            tone.isLooping = true
        }
        tone.audioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        ringtone = tone
        playing = true
        tone.play()
        startVibration(app)
        val audio = app.getSystemService(AudioManager::class.java)
        audio.mode = AudioManager.MODE_RINGTONE
    }

    @Synchronized
    fun stop(context: Context? = null) {
        playing = false
        try {
            ringtone?.stop()
        } catch (_: Exception) {
        }
        ringtone = null
        val app = context?.applicationContext
        if (app != null) {
            vibrator(app)?.cancel()
            app.getSystemService(AudioManager::class.java).mode = AudioManager.MODE_NORMAL
        }
    }

    private fun startVibration(context: Context) {
        val pattern = longArrayOf(0, 600, 800, 600)
        val vibrator = vibrator(context) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(pattern, 0)
        }
    }

    private fun vibrator(context: Context): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getSystemService(VibratorManager::class.java).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Vibrator::class.java)
        }
    }
}
