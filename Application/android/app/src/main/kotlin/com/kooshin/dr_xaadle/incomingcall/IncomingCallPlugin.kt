package com.kooshin.dr_xaadle.incomingcall

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

object IncomingCallPlugin : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private const val METHOD_CHANNEL = "com.kooshin.dr_xaadle/incoming_call"
    private const val EVENT_CHANNEL = "com.kooshin.dr_xaadle/incoming_call_events"

    private var methodChannel: MethodChannel? = null
    private var events: EventChannel.EventSink? = null
    private var appContext: Context? = null

    fun register(context: Context, engine: FlutterEngine) {
        appContext = context.applicationContext
        IncomingCallNotifier.ensureChannel(context)
        methodChannel = MethodChannel(engine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
        methodChannel?.setMethodCallHandler(this)
        EventChannel(engine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(this)
    }

    fun emitIncoming(payload: IncomingCallPayload) {
        emit(mapOf("event" to "incoming") + payload.toMap())
    }

    fun emitAccepted(payload: IncomingCallPayload) {
        appContext?.let { IncomingCallPrefs.savePendingAccept(it, payload) }
        emit(mapOf("event" to "accepted") + payload.toMap())
    }

    fun emitDeclined(payload: IncomingCallPayload) {
        emit(mapOf("event" to "declined") + payload.toMap())
    }

    fun emitEnded(callId: String, status: String) {
        emit(mapOf("event" to "ended", "callId" to callId, "status" to status))
    }

    private fun emit(payload: Map<String, String>) {
        val sink = events
        if (sink == null) {
            return
        }
        android.os.Handler(android.os.Looper.getMainLooper()).post {
            sink.success(payload)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val context = appContext
        if (context == null) {
            result.error("no_context", "Incoming call plugin is not ready.", null)
            return
        }
        when (call.method) {
            "syncSession" -> {
                IncomingCallPrefs.syncSession(
                    context,
                    call.argument<String>("apiBaseUrl").orEmpty(),
                    call.argument<String>("accessToken").orEmpty(),
                    call.argument<String>("refreshToken").orEmpty(),
                    call.argument<String>("userId").orEmpty(),
                )
                result.success(null)
            }
            "clearSession" -> {
                IncomingCallPrefs.clearSession(context)
                IncomingCallController.stopIncoming(context)
                result.success(null)
            }
            "setForeground" -> {
                IncomingCallPrefs.setFlutterForeground(
                    context,
                    call.argument<Boolean>("value") == true,
                )
                result.success(null)
            }
            "setInCall" -> {
                IncomingCallPrefs.setInCall(context, call.argument<Boolean>("value") == true)
                result.success(null)
            }
            "dismiss" -> {
                IncomingCallController.stopIncoming(
                    context,
                    call.argument<String>("callId"),
                )
                result.success(null)
            }
            "startDefaultRingtone" -> {
                CallRingtone.start(context)
                result.success(null)
            }
            "stopDefaultRingtone" -> {
                CallRingtone.stop(context)
                result.success(null)
            }
            "handoffToOverlay" -> {
                IncomingCallController.handoffToOverlay(context)
                result.success(null)
            }
            "consumePendingAccept" -> {
                val pending = IncomingCallPrefs.consumePendingAccept(context)
                result.success(pending?.toMap())
            }
            "openFullScreenSettings" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                    val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
                        .setData(android.net.Uri.parse("package:${context.packageName}"))
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    context.startActivity(intent)
                }
                result.success(null)
            }
            "canUseFullScreenIntent" -> {
                val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                    context.getSystemService(NotificationManager::class.java)
                        .canUseFullScreenIntent()
                } else {
                    true
                }
                result.success(allowed)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        this.events = events
    }

    override fun onCancel(arguments: Any?) {
        events = null
    }
}
