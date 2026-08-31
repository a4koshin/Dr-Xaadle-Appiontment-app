package com.kooshin.dr_xaadle.incomingcall

import android.content.Intent
import android.os.Bundle

data class IncomingCallPayload(
    val callId: String,
    val callerId: String,
    val callerName: String,
    val callType: String,
    val receiverId: String,
    val appointmentId: String,
    val timeoutMs: Long = DEFAULT_TIMEOUT_MS,
) {
    val isVideo: Boolean get() = callType == "video"

    val headline: String
        get() = if (isVideo) "Incoming video call" else "Incoming audio call"

    fun toBundle(): Bundle {
        return Bundle().apply {
            putString(EXTRA_CALL_ID, callId)
            putString(EXTRA_CALLER_ID, callerId)
            putString(EXTRA_CALLER_NAME, callerName)
            putString(EXTRA_CALL_TYPE, callType)
            putString(EXTRA_RECEIVER_ID, receiverId)
            putString(EXTRA_APPOINTMENT_ID, appointmentId)
            putLong(EXTRA_TIMEOUT_MS, timeoutMs)
        }
    }

    fun fill(intent: Intent): Intent {
        intent.putExtras(toBundle())
        return intent
    }

    fun toMap(): Map<String, String> {
        return mapOf(
            EXTRA_CALL_ID to callId,
            EXTRA_CALLER_ID to callerId,
            EXTRA_CALLER_NAME to callerName,
            EXTRA_CALL_TYPE to callType,
            EXTRA_RECEIVER_ID to receiverId,
            EXTRA_APPOINTMENT_ID to appointmentId,
            EXTRA_TIMEOUT_MS to timeoutMs.toString(),
        )
    }

    companion object {
        const val CHANNEL_ID = "dr_xaadle_incoming_calls"
        const val NOTIFICATION_ID = 41001
        const val DEFAULT_TIMEOUT_MS = 30_000L

        const val ACTION_ACCEPT = "com.kooshin.dr_xaadle.incomingcall.ACCEPT"
        const val ACTION_DECLINE = "com.kooshin.dr_xaadle.incomingcall.DECLINE"
        const val ACTION_ENDED = "com.kooshin.dr_xaadle.incomingcall.ENDED"
        const val ACTION_TIMEOUT = "com.kooshin.dr_xaadle.incomingcall.TIMEOUT"

        const val EXTRA_CALL_ID = "callId"
        const val EXTRA_CALLER_ID = "callerId"
        const val EXTRA_CALLER_NAME = "callerName"
        const val EXTRA_CALL_TYPE = "callType"
        const val EXTRA_RECEIVER_ID = "receiverId"
        const val EXTRA_APPOINTMENT_ID = "appointmentId"
        const val EXTRA_TIMEOUT_MS = "timeoutMs"
        const val EXTRA_ACCEPTED = "incomingCallAccepted"

        fun from(data: Map<String, String>): IncomingCallPayload? {
            val callId = data[EXTRA_CALL_ID].orEmpty()
            val callerId = data[EXTRA_CALLER_ID].orEmpty()
            val receiverId = data[EXTRA_RECEIVER_ID].orEmpty()
            if (callId.isEmpty() || callerId.isEmpty() || receiverId.isEmpty()) {
                return null
            }
            val timeout = data[EXTRA_TIMEOUT_MS]?.toLongOrNull() ?: DEFAULT_TIMEOUT_MS
            return IncomingCallPayload(
                callId = callId,
                callerId = callerId,
                callerName = data[EXTRA_CALLER_NAME]?.ifBlank { null } ?: "Dr Xaadle",
                callType = if (data[EXTRA_CALL_TYPE] == "video") "video" else "audio",
                receiverId = receiverId,
                appointmentId = data[EXTRA_APPOINTMENT_ID].orEmpty(),
                timeoutMs = timeout,
            )
        }

        fun from(intent: Intent?): IncomingCallPayload? {
            val extras = intent?.extras ?: return null
            val data = extras.keySet().associateWith { key ->
                extras.get(key)?.toString().orEmpty()
            }
            return from(data)
        }
    }
}
