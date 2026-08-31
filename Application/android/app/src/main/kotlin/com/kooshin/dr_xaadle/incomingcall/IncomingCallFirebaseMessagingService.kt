package com.kooshin.dr_xaadle.incomingcall

import com.google.firebase.messaging.RemoteMessage
import com.kooshin.dr_xaadle.ChatNotificationChannel
import io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingService

class IncomingCallFirebaseMessagingService : FlutterFirebaseMessagingService() {
    override fun onCreate() {
        super.onCreate()
        ChatNotificationChannel.ensure(this)
    }

    override fun onMessageReceived(remoteMessage: RemoteMessage) {
        if (IncomingCallController.onRemoteMessage(this, remoteMessage.data)) {
            return
        }
        super.onMessageReceived(remoteMessage)
    }
}
