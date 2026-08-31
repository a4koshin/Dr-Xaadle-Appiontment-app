package com.kooshin.dr_xaadle.incomingcall

import android.content.Context
import android.content.Intent
import android.util.Log

object IncomingCallController {
    private const val TAG = "IncomingCall"

    fun onRemoteMessage(context: Context, data: Map<String, String>): Boolean {
        return when (data["type"]) {
            "incoming_call" -> {
                val payload = IncomingCallPayload.from(data)
                if (payload == null) {
                    Log.w(TAG, "Ignoring incoming_call without required ids")
                } else {
                    startIncoming(context, payload)
                }
                true
            }
            "incoming_call_ended" -> {
                val callId = data["callId"].orEmpty()
                if (callId.isNotEmpty()) {
                    stopIncoming(context, callId)
                    IncomingCallPlugin.emitEnded(callId, data["status"].orEmpty())
                }
                true
            }
            else -> false
        }
    }

    fun startIncoming(context: Context, payload: IncomingCallPayload) {
        val app = context.applicationContext
        val ringingId = IncomingCallPrefs.ringingCallId(app)
        if (ringingId.isNotEmpty() && ringingId != payload.callId) {
            IncomingCallApi.respondAsync(app, payload.callId, "busy")
            return
        }
        if (IncomingCallPrefs.isInCall(app) && ringingId != payload.callId) {
            IncomingCallApi.respondAsync(app, payload.callId, "busy")
            return
        }
        if (IncomingCallPrefs.isFlutterForeground(app) && !IncomingCallPrefs.isInCall(app)) {
            IncomingCallPlugin.emitIncoming(payload)
            CallRingtone.start(app)
            return
        }
        IncomingCallService.start(app, payload)
    }

    fun stopIncoming(context: Context, callId: String? = null) {
        val app = context.applicationContext
        val ringingId = IncomingCallPrefs.ringingCallId(app)
        if (callId != null && ringingId.isNotEmpty() && ringingId != callId) {
            return
        }
        IncomingCallService.stop(app)
        IncomingCallActivity.finishIfShowing()
        CallRingtone.stop(app)
    }

    fun handoffToOverlay(context: Context) {
        val app = context.applicationContext
        IncomingCallService.stop(app)
        IncomingCallActivity.finishIfShowing()
        CallRingtone.start(app)
    }
}
