package com.kooshin.dr_xaadle.incomingcall

import android.content.Context
import android.util.Log
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

object IncomingCallApi {
    private const val TAG = "IncomingCallApi"

    fun respondAsync(context: Context, callId: String, action: String) {
        Thread {
            try {
                respond(context.applicationContext, callId, action)
            } catch (error: Exception) {
                Log.w(TAG, "Could not notify backend of $action for $callId", error)
            }
        }.start()
    }

    fun respond(context: Context, callId: String, action: String) {
        val base = IncomingCallPrefs.apiBaseUrl(context).trimEnd('/')
        if (base.isEmpty() || callId.isEmpty()) {
            return
        }

        var token = IncomingCallPrefs.accessToken(context)
        var status = postRespond(base, token, callId, action)
        if (status == 401) {
            refresh(context, base)
            token = IncomingCallPrefs.accessToken(context)
            status = postRespond(base, token, callId, action)
        }
        if (status !in 200..299) {
            Log.w(TAG, "respond $action failed with HTTP $status")
        }
    }

    private fun postRespond(
        base: String,
        token: String,
        callId: String,
        action: String,
    ): Int {
        val body = JSONObject().put("action", action).toString()
        return request("POST", "$base/calls/$callId/respond", token, body)
    }

    private fun refresh(context: Context, base: String) {
        val refreshToken = IncomingCallPrefs.refreshToken(context)
        if (refreshToken.isEmpty()) {
            return
        }
        val body = JSONObject().put("refreshToken", refreshToken).toString()
        val url = URL("$base/auth/refresh")
        val connection = (url.openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 12_000
            readTimeout = 12_000
            doOutput = true
            setRequestProperty("Content-Type", "application/json")
            setRequestProperty("Accept", "application/json")
        }
        try {
            connection.outputStream.use { it.write(body.toByteArray()) }
            if (connection.responseCode !in 200..299) {
                return
            }
            val json = JSONObject(connection.inputStream.bufferedReader().readText())
            val data = json.optJSONObject("data") ?: return
            val access = data.optString("accessToken")
            val nextRefresh = data.optString("refreshToken")
            if (access.isNotEmpty() && nextRefresh.isNotEmpty()) {
                IncomingCallPrefs.saveTokens(context, access, nextRefresh)
            }
        } finally {
            connection.disconnect()
        }
    }

    private fun request(method: String, url: String, token: String, body: String): Int {
        val connection = (URL(url).openConnection() as HttpURLConnection).apply {
            requestMethod = method
            connectTimeout = 12_000
            readTimeout = 12_000
            doOutput = true
            setRequestProperty("Content-Type", "application/json")
            setRequestProperty("Accept", "application/json")
            if (token.isNotEmpty()) {
                setRequestProperty("Authorization", "Bearer $token")
            }
        }
        return try {
            connection.outputStream.use { it.write(body.toByteArray()) }
            connection.responseCode
        } finally {
            connection.disconnect()
        }
    }
}
