# Android incoming-call experience

Dr Xaadle uses a **native Android incoming-call UI**, not a tap on a normal Flutter notification. Socket.IO still does WebRTC signaling. Firebase Cloud Messaging wakes the device when the app is backgrounded, another app is open, the process is killed, or the screen is locked.

iOS is unchanged in this task.

## Flow

1. A doctor or patient starts an audio/video call on `/call`.
2. The server rings over Socket.IO and sends a **data-only**, high-priority FCM message to the receiver’s Android devices.
3. If Flutter is in the foreground, the existing in-app overlay is used.
4. Otherwise Android starts `IncomingCallService` (foreground service, `shortService`) with a `CallStyle` notification and a **full-screen intent**.
5. `IncomingCallActivity` can show over the lock screen (`showWhenLocked` / `turnScreenOn`). It does not bypass the keyguard for the rest of the OS; it uses `KeyguardManager.requestDismissKeyguard`.
6. **Accept** opens `MainActivity` and Flutter joins the existing WebRTC call (`call:accept`).
7. **Decline** calls `POST /api/calls/:callId/respond` (`action: "declined"`) and dismisses the UI.
8. Unanswered calls stay `ringing` until the server 30s timeout marks them `missed` and sends `incoming_call_ended` so the native UI closes.

## FCM payload

Data-only (no `notification` key, so the system tray does not swallow the message):

```json
{
  "type": "incoming_call",
  "callId": "call_123",
  "callerId": "user_123",
  "callerName": "Dr Xaadle",
  "callType": "video",
  "receiverId": "patient-1",
  "appointmentId": "appt-1",
  "timeoutMs": "30000"
}
```

No medical content. `appointmentId` / `receiverId` are only for signaling.

Dismiss payload: `{ "type": "incoming_call_ended", "callId": "...", "status": "missed" }`.

Android devices only (`device_tokens.platform = "android"`).

## Manifest and permissions

| Permission / component | Why |
| --- | --- |
| `POST_NOTIFICATIONS` | Show the incoming-call notification (Android 13+) |
| `USE_FULL_SCREEN_INTENT` | Launch `IncomingCallActivity` from a high-priority call notification (Android 10+; user-revocable on Android 14+) |
| `FOREGROUND_SERVICE` | Keep ringing while the UI is up |
| `FOREGROUND_SERVICE_SHORT_SERVICE` | Android 14+ type for the ~30s ring |
| `TURN_SCREEN_ON` | Turn the display on for the incoming UI |
| `VIBRATE` | Ring vibration |
| `WAKE_LOCK` | Keep the CPU awake while ringing |
| `IncomingCallActivity` | Dedicated incoming UI (`showWhenLocked`, `turnScreenOn`, `singleInstance`) |
| `IncomingCallService` | FGS + ringtone; notification uses `NotificationCompat.CallStyle` + `setFullScreenIntent` |
| `IncomingCallFirebaseMessagingService` | Handles `incoming_call` / `incoming_call_ended`; replaces FlutterFire’s empty FCM service |
| `IncomingCallActionReceiver` | Accept / Decline from the notification |

Notification channel: `dr_xaadle_incoming_calls`, importance **HIGH** (required for full-screen / heads-up).

## Busy

The backend already records `busy` if the receiver has an active call. The native layer also ignores a second `incoming_call` while another call is ringing or Flutter reports `inCall`, and POSTs `action: "busy"`.

## REST

`POST /api/calls/:callId/respond` with `{ "action": "declined" | "busy" }` (JWT). Used when Flutter is not running.

## Device test checklist

1. App open  
2. App background  
3. Another app open  
4. App terminated  
5. Screen locked  
6. Accept  
7. Decline  
8. Missed  
9. Audio  
10. Video  
11. Incoming while already on a call  

On Android 14+, if the full-screen UI does not appear over the lock screen, enable full-screen notifications for Dr Xaadle in system settings.
