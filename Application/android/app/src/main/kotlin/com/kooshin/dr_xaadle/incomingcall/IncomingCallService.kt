package com.kooshin.dr_xaadle.incomingcall

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager

class IncomingCallService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var wakeLock: PowerManager.WakeLock? = null
    private var payload: IncomingCallPayload? = null

    private val timeoutRunnable = Runnable {
        val current = payload
        IncomingCallController.stopIncoming(this, current?.callId)
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }

        val next = IncomingCallPayload.from(intent)
        if (next == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        payload = next
        IncomingCallPrefs.setRingingCallId(this, next.callId)

        val notification = IncomingCallNotifier.build(this, next)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                IncomingCallPayload.NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SHORT_SERVICE,
            )
        } else {
            startForeground(IncomingCallPayload.NOTIFICATION_ID, notification)
        }

        startAlert()
        handler.removeCallbacks(timeoutRunnable)
        handler.postDelayed(timeoutRunnable, next.timeoutMs)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(timeoutRunnable)
        stopAlert()
        IncomingCallPrefs.setRingingCallId(this, null)
        super.onDestroy()
    }

    private fun startAlert() {
        CallRingtone.start(this)
        val power = getSystemService(PowerManager::class.java)
        wakeLock = power.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "drxaadle:incoming_call",
        ).apply {
            setReferenceCounted(false)
            acquire(payload?.timeoutMs?.plus(5_000) ?: 35_000)
        }
    }

    private fun stopAlert() {
        if (wakeLock?.isHeld == true) {
            wakeLock?.release()
        }
        wakeLock = null
    }

    companion object {
        private const val ACTION_STOP = "com.kooshin.dr_xaadle.incomingcall.STOP_SERVICE"

        fun start(context: Context, payload: IncomingCallPayload) {
            val intent = Intent(context, IncomingCallService::class.java)
            payload.fill(intent)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, IncomingCallService::class.java))
        }
    }
}
