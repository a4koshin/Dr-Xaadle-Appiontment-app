package com.kooshin.dr_xaadle.incomingcall

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class IncomingCallActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val payload = IncomingCallPayload.from(intent) ?: return
        val app = context.applicationContext
        when (intent.action) {
            IncomingCallPayload.ACTION_DECLINE -> {
                IncomingCallController.stopIncoming(app, payload.callId)
                IncomingCallApi.respondAsync(app, payload.callId, "declined")
                IncomingCallPlugin.emitDeclined(payload)
            }
            IncomingCallPayload.ACTION_ACCEPT -> {
                IncomingCallController.stopIncoming(app, payload.callId)
                IncomingCallPlugin.emitAccepted(payload)
                IncomingCallNotifier.launchMain(app, payload)
            }
            IncomingCallPayload.ACTION_ENDED,
            IncomingCallPayload.ACTION_TIMEOUT -> {
                IncomingCallController.stopIncoming(app, payload.callId)
            }
        }
    }
}
