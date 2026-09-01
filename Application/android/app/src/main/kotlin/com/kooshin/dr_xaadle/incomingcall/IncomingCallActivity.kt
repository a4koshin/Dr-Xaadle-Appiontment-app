package com.kooshin.dr_xaadle.incomingcall

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import android.widget.ImageButton
import android.widget.ImageView
import android.widget.TextView
import com.kooshin.dr_xaadle.R

class IncomingCallActivity : Activity() {
    private var payload: IncomingCallPayload? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        showing = this
        configureLockScreen()
        setContentView(R.layout.activity_incoming_call)

        payload = IncomingCallPayload.from(intent)
        val current = payload
        if (current == null) {
            finish()
            return
        }

        bindUi(current)

        findViewById<ImageButton>(R.id.incomingCallDecline).setOnClickListener {
            sendAction(IncomingCallPayload.ACTION_DECLINE)
        }
        findViewById<ImageButton>(R.id.incomingCallAccept).setOnClickListener {
            sendAction(IncomingCallPayload.ACTION_ACCEPT)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        payload = IncomingCallPayload.from(intent)
        payload?.let(::bindUi)
    }

    override fun onDestroy() {
        if (showing === this) {
            showing = null
        }
        super.onDestroy()
    }

    private fun bindUi(current: IncomingCallPayload) {
        findViewById<TextView>(R.id.incomingCallHeadline).text =
            if (current.isVideo) "VIDEO CALL" else "AUDIO CALL"
        findViewById<TextView>(R.id.incomingCallName).text = current.callerName
        findViewById<TextView>(R.id.incomingCallSubtitle).text = current.headline
        findViewById<TextView>(R.id.incomingCallInitials).text =
            initialsFromName(current.callerName)
        findViewById<ImageView>(R.id.incomingCallTypeIcon).setImageResource(
            if (current.isVideo) R.drawable.ic_incoming_video else R.drawable.ic_incoming_audio,
        )
        findViewById<ImageButton>(R.id.incomingCallAccept).setImageResource(
            if (current.isVideo) R.drawable.ic_call_video_accept else R.drawable.ic_call_accept,
        )
    }

    private fun sendAction(action: String) {
        val current = payload ?: return
        val intent = Intent(this, IncomingCallActionReceiver::class.java).setAction(action)
        current.fill(intent)
        sendBroadcast(intent)
        finish()
    }

    private fun configureLockScreen() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
            )
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val keyguard = getSystemService(KeyguardManager::class.java)
            keyguard.requestDismissKeyguard(this, null)
        }
    }

    private fun initialsFromName(name: String): String {
        val cleaned = name.replace(Regex("^Dr\\.?\\s*", RegexOption.IGNORE_CASE), "").trim()
        val parts = cleaned.split(Regex("\\s+")).filter { it.isNotEmpty() }
        if (parts.isEmpty()) {
            return "?"
        }
        if (parts.size == 1) {
            val token = parts.first()
            return if (token.length >= 2) {
                token.substring(0, 2).uppercase()
            } else {
                token.uppercase()
            }
        }
        return "${parts.first().first()}${parts.last().first()}".uppercase()
    }

    companion object {
        private var showing: IncomingCallActivity? = null

        fun intent(context: Context, payload: IncomingCallPayload): Intent {
            return payload.fill(
                Intent(context, IncomingCallActivity::class.java)
                    .addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_NO_USER_ACTION,
                    ),
            )
        }

        fun finishIfShowing() {
            showing?.finish()
        }
    }
}
