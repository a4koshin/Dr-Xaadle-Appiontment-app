package com.kooshin.dr_xaadle.incomingcall

import android.content.Context

object IncomingCallPrefs {
    private const val PREFS = "incoming_call_bridge"
    private const val API_BASE_URL = "apiBaseUrl"
    private const val ACCESS_TOKEN = "accessToken"
    private const val REFRESH_TOKEN = "refreshToken"
    private const val USER_ID = "userId"
    private const val FLUTTER_FOREGROUND = "flutterForeground"
    private const val IN_CALL = "inCall"
    private const val RINGING_CALL_ID = "ringingCallId"
    private const val PENDING_ACCEPT = "pendingAccept"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun syncSession(
        context: Context,
        apiBaseUrl: String,
        accessToken: String,
        refreshToken: String,
        userId: String,
    ) {
        prefs(context).edit()
            .putString(API_BASE_URL, apiBaseUrl)
            .putString(ACCESS_TOKEN, accessToken)
            .putString(REFRESH_TOKEN, refreshToken)
            .putString(USER_ID, userId)
            .apply()
    }

    fun clearSession(context: Context) {
        prefs(context).edit()
            .remove(ACCESS_TOKEN)
            .remove(REFRESH_TOKEN)
            .remove(USER_ID)
            .remove(PENDING_ACCEPT)
            .putBoolean(IN_CALL, false)
            .putBoolean(FLUTTER_FOREGROUND, false)
            .apply()
    }

    fun apiBaseUrl(context: Context): String =
        prefs(context).getString(API_BASE_URL, "").orEmpty()

    fun accessToken(context: Context): String =
        prefs(context).getString(ACCESS_TOKEN, "").orEmpty()

    fun refreshToken(context: Context): String =
        prefs(context).getString(REFRESH_TOKEN, "").orEmpty()

    fun saveTokens(context: Context, accessToken: String, refreshToken: String) {
        prefs(context).edit()
            .putString(ACCESS_TOKEN, accessToken)
            .putString(REFRESH_TOKEN, refreshToken)
            .apply()
    }

    fun setFlutterForeground(context: Context, value: Boolean) {
        prefs(context).edit().putBoolean(FLUTTER_FOREGROUND, value).apply()
    }

    fun isFlutterForeground(context: Context): Boolean =
        prefs(context).getBoolean(FLUTTER_FOREGROUND, false)

    fun setInCall(context: Context, value: Boolean) {
        prefs(context).edit().putBoolean(IN_CALL, value).apply()
    }

    fun isInCall(context: Context): Boolean = prefs(context).getBoolean(IN_CALL, false)

    fun setRingingCallId(context: Context, callId: String?) {
        prefs(context).edit().putString(RINGING_CALL_ID, callId).apply()
    }

    fun ringingCallId(context: Context): String =
        prefs(context).getString(RINGING_CALL_ID, "").orEmpty()

    fun savePendingAccept(context: Context, payload: IncomingCallPayload) {
        val encoded = payload.toMap().entries.joinToString("\n") { "${it.key}=${it.value}" }
        prefs(context).edit().putString(PENDING_ACCEPT, encoded).apply()
    }

    fun consumePendingAccept(context: Context): IncomingCallPayload? {
        val encoded = prefs(context).getString(PENDING_ACCEPT, null) ?: return null
        prefs(context).edit().remove(PENDING_ACCEPT).apply()
        val data = encoded.lineSequence()
            .mapNotNull { line ->
                val index = line.indexOf('=')
                if (index <= 0) {
                    null
                } else {
                    line.substring(0, index) to line.substring(index + 1)
                }
            }
            .toMap()
        return IncomingCallPayload.from(data)
    }
}
