package com.kooshin.dr_xaadle.incomingcall

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.Person
import com.kooshin.dr_xaadle.MainActivity
import com.kooshin.dr_xaadle.R

object IncomingCallNotifier {
    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val manager = context.getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            IncomingCallPayload.CHANNEL_ID,
            "Incoming calls",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Full-screen incoming audio and video calls"
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            // Sound stays off on the channel so the looping default ringtone
            // is played once by CallRingtone, not by the notification too.
            setSound(null, null)
            enableVibration(true)
            vibrationPattern = longArrayOf(0, 500, 500, 500)
            setBypassDnd(false)
        }
        manager.createNotificationChannel(channel)
    }

    fun build(context: Context, payload: IncomingCallPayload): Notification {
        ensureChannel(context)
        val caller = Person.Builder()
            .setName(payload.callerName)
            .setImportant(true)
            .build()

        val decline = actionPending(context, IncomingCallPayload.ACTION_DECLINE, payload, 11)
        val accept = actionPending(context, IncomingCallPayload.ACTION_ACCEPT, payload, 12)
        val fullScreen = PendingIntent.getActivity(
            context,
            13,
            IncomingCallActivity.intent(context, payload),
            pendingFlags(),
        )

        val builder = NotificationCompat.Builder(context, IncomingCallPayload.CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_incoming_call)
            .setContentTitle(payload.headline)
            .setContentText(payload.callerName)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setOngoing(true)
            .setAutoCancel(false)
            .setTimeoutAfter(payload.timeoutMs + 5_000)
            .setFullScreenIntent(fullScreen, true)
            .setContentIntent(fullScreen)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .setColor(0xFF3FB489.toInt())

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setStyle(
                NotificationCompat.CallStyle.forIncomingCall(caller, decline, accept),
            )
        } else {
            builder
                .addAction(0, "Decline", decline)
                .addAction(0, "Accept", accept)
        }

        return builder.build()
    }

    private fun actionPending(
        context: Context,
        action: String,
        payload: IncomingCallPayload,
        requestCode: Int,
    ): PendingIntent {
        val intent = Intent(context, IncomingCallActionReceiver::class.java)
            .setAction(action)
        payload.fill(intent)
        return PendingIntent.getBroadcast(context, requestCode, intent, pendingFlags())
    }

    fun pendingFlags(): Int {
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            flags = flags or PendingIntent.FLAG_IMMUTABLE
        }
        return flags
    }

    fun launchMain(context: Context, payload: IncomingCallPayload) {
        val intent = Intent(context, MainActivity::class.java)
            .addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
            )
            .putExtra(IncomingCallPayload.EXTRA_ACCEPTED, true)
        payload.fill(intent)
        context.startActivity(intent)
    }
}
