package com.kooshin.dr_xaadle

import com.kooshin.dr_xaadle.incomingcall.IncomingCallPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ChatNotificationChannel.ensure(this)
        IncomingCallPlugin.register(this, flutterEngine)
        ChatAlertSound.register(this, flutterEngine)
    }
}
