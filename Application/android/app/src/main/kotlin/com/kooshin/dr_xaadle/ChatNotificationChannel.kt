package com.kooshin.dr_xaadle

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.Settings

/**
 * Chat/message notification channel that uses the device default
 * notification sound. Channel sound is immutable after first create,
 * so a new id is used instead of mutating [LEGACY_ID].
 */
object ChatNotificationChannel {
    const val LEGACY_ID = "dr_xaadle_alerts"
    const val ID = "dr_xaadle_messages_v2"
    const val NAME = "Messages"
    private const val DESCRIPTION = "Chat message notifications"

    fun ensure(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (manager.getNotificationChannel(ID) != null) {
            return
        }
        val channel = NotificationChannel(
            ID,
            NAME,
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = DESCRIPTION
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setSound(defaultNotificationSound(), notificationAudioAttributes())
            enableVibration(true)
            setShowBadge(true)
            setBypassDnd(false)
        }
        manager.createNotificationChannel(channel)
    }

    fun canPlaySound(context: Context): Boolean {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return true
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && !manager.areNotificationsEnabled()) {
            return false
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return true
        }
        ensure(context)
        val channel = manager.getNotificationChannel(ID) ?: return true
        return channel.importance > NotificationManager.IMPORTANCE_NONE &&
            channel.importance >= NotificationManager.IMPORTANCE_DEFAULT
    }

    fun defaultNotificationSound(): Uri? {
        return RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            ?: Settings.System.DEFAULT_NOTIFICATION_URI
    }

    fun notificationAudioAttributes(): AudioAttributes {
        return AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
    }
}
