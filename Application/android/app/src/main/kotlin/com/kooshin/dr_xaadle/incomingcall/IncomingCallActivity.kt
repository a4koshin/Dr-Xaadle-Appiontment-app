package com.kooshin.dr_xaadle.incomingcall

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import android.widget.Button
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

        findViewById<TextView>(R.id.incomingCallHeadline).text = current.headline
        findViewById<TextView>(R.id.incomingCallName).text = current.callerName
        findViewById<Button>(R.id.incomingCallDecline).setOnClickListener {
            sendAction(IncomingCallPayload.ACTION_DECLINE)
        }
        findViewById<Button>(R.id.incomingCallAccept).setOnClickListener {
            sendAction(IncomingCallPayload.ACTION_ACCEPT)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        payload = IncomingCallPayload.from(intent)
        payload?.let {
            findViewById<TextView>(R.id.incomingCallHeadline).text = it.headline
            findViewById<TextView>(R.id.incomingCallName).text = it.callerName
        }
    }

    override fun onDestroy() {
        if (showing === this) {
            showing = null
        }
        super.onDestroy()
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
