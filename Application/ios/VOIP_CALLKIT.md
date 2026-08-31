# iOS incoming calls (PushKit + CallKit)

Dr Xaadle presents a native iPhone incoming-call UI for audio and video calls. Chat alerts still use Firebase Cloud Messaging (FCM). Incoming calls on iOS do **not** use FCM.

```text
Caller
  → backend /call initiate
  → APNs VoIP push (topic: {bundleId}.voip)
  → PushKit
  → CallKit native UI
  → Accept
  → Flutter WebRTC (existing audio/video screens)
```

The VoIP device token is **not** the FCM/APNs alert token. They are stored and sent separately.

VoIP payloads contain only display-safe identifiers (`callId`, `callerId`, `callerName`, `callType`). They never include diagnosis, prescription, or medical history.

## What this repo already configures

| Item | Location | Status |
|------|----------|--------|
| Background Modes: Audio, Voice over IP, Remote notifications | `ios/Runner/Info.plist` `UIBackgroundModes` | In source |
| Microphone + camera usage strings | `ios/Runner/Info.plist` | In source |
| Push Notifications entitlement | `ios/Runner/Runner.entitlements` `aps-environment` | `development` |
| PushKit registry + CallKit provider | `IncomingCallManager.swift` | In source |
| Flutter bridge | `IncomingCallPlugin.swift` | Same channels as Android |
| VoIP token REST | `PATCH/DELETE /api/auth/voip-token` | Backend |
| APNs VoIP send | `backend/src/lib/apnsVoip.ts` | Needs Apple key |

Xcode Simulator **cannot** receive VoIP pushes. Use a physical iPhone.

Locked-screen incoming calls are **not** verified in this environment. Treat them as untested until the checklist below is run on a real device.

## 1. Apple Developer — App ID

1. Open [Apple Developer](https://developer.apple.com/account) → **Identifiers**.
2. Select App ID `com.kooshin.drXaadle` (or create it if missing).
3. Enable **Push Notifications**.
4. Save. You do **not** need a separate “VoIP Services Certificate” when using an APNs Auth Key (`.p8`) as below. The VoIP topic is `{bundleId}.voip`.

## 2. Apple Developer — APNs Auth Key (.p8)

1. **Keys** → **+** → enable **Apple Push Notifications service (APNs)**.
2. Download the `.p8` once. Store it in a secrets manager, not git.
3. Note:
   - **Key ID** (10 characters)
   - **Team ID** (Membership page)
   - Bundle ID: `com.kooshin.drXaadle`

## 3. Backend environment

Set these in `backend/.env`:

```bash
APNS_KEY_ID=XXXXXXXXXX
APNS_TEAM_ID=XXXXXXXXXX
APNS_BUNDLE_ID=com.kooshin.drXaadle
APNS_KEY_P8="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----"
APNS_PRODUCTION=false
```

- Sandbox (`APNS_PRODUCTION=false`): Xcode debug / development provisioning, `api.sandbox.push.apple.com`.
- Production / TestFlight / App Store: `APNS_PRODUCTION=true` and `api.push.apple.com`.
- Put the **complete PEM text** in `backend/.env` as **one quoted line**. Multiline unquoted PEM is truncated to the BEGIN header and JWT signing fails.
- Alternatively set `APNS_KEY_P8` to an absolute path of a local `.p8` file that is gitignored.
- Do **not** put the `.p8` file in the Flutter/iOS app, git, or API responses.
- Restart the API after changing these values.
- Apply the Prisma migration `20260831190000_voip_device_tokens` (`voip_device_tokens` is separate from `device_tokens` / FCM).

The server sends:

- `apns-push-type: voip`
- `apns-topic: com.kooshin.drXaadle.voip`
- `apns-priority: 10`

It does **not** send a second VoIP push when a call ends (Apple requires every VoIP push to report a CallKit call). Missed / cancelled calls are closed locally via the 30s CallKit timeout, Socket.IO `call:end`, and Flutter `dismiss`.

## 4. Xcode project (physical device)

1. Open `Application/ios/Runner.xcworkspace` (not the `.xcodeproj`).
2. Select the **Runner** target → **Signing & Capabilities**.
3. Team: the **paid** Apple Developer team that owns App ID `com.kooshin.drXaadle` (must match `APNS_TEAM_ID` in `backend/.env`). Add that Apple ID in **Xcode → Settings → Accounts**. A personal/free team cannot provision Push Notifications or `aps-environment`, so local device runs currently omit that entitlement so the app can install. After the paid team is on this Mac, put this back in `Runner/Runner.entitlements`:

   ```xml
   <key>aps-environment</key>
   <string>development</string>
   ```

   Then set `DEVELOPMENT_TEAM` to the paid team in `ios/Flutter/Debug.xcconfig`, `Release.xcconfig`, and the Runner target.
4. After the paid team is selected, confirm **Push Notifications** is present. If Xcode removed it, click **+ Capability** → **Push Notifications**.
5. **Background Modes** should include:
   - Audio, AirPlay, and Picture in Picture
   - Voice over IP
   - Remote notifications
6. Do **not** add extra entitlements (Associated Domains, App Groups, etc.) for this feature.
7. `Runner.entitlements` with the paid team:
   - Debug / development devices: `aps-environment` = `development`
   - Archive for TestFlight / App Store: `aps-environment` = `production` (Xcode usually does this on a Distribution profile).
8. Connect an iPhone, select it as the run destination, and install a **development** build. The first launch must register PushKit immediately (this is done in `AppDelegate`).

Optional: add a 40×40 single-channel template PNG named `CallKitIcon` to `Assets.xcassets` for the CallKit system UI. If it is missing, CallKit uses a generic icon.

## 5. App permissions on the iPhone

On first call, iOS will prompt for microphone (and camera for video). The user must allow:

- Microphone
- Camera (video)
- Notifications (for FCM **chat** only; CallKit incoming UI does not depend on the notification permission toggle)

## 6. Flutter / native events

Channel: `com.kooshin.dr_xaadle/incoming_call`  
Events: `com.kooshin.dr_xaadle/incoming_call_events`

| Native (iOS) | Flutter |
|---------------|---------|
| `incomingCall` | apply ringing state |
| `callAccepted` | accept + open WebRTC screen |
| `callRejected` | reject / reset |
| `callEnded` | hang up or clear ringing |
| `voipToken` | `PATCH /api/auth/voip-token` |

If the app was terminated, CallKit answer stores a pending accept in `UserDefaults`. Flutter consumes it after login via `consumePendingAccept`.

## 7. Physical-device checklist

Run each item on a real iPhone after APNs keys are in `.env` and both users are logged in.

| # | Scenario | Expected |
|---|----------|----------|
| 1 | App foreground | CallKit incoming UI |
| 2 | App backgrounded | CallKit incoming UI |
| 3 | Another app in front | CallKit incoming UI |
| 4 | App terminated (swipe away) | CallKit incoming UI |
| 5 | Screen locked | CallKit on lock screen — **confirm on device; do not assume** |
| 6 | Audio call | `hasVideo` false |
| 7 | Video call | `hasVideo` true; camera after accept |
| 8 | Accept | Flutter WebRTC connects |
| 9 | Decline | Call marked rejected; caller sees declined |
| 10 | Missed | Chat shows missed-call system message |
| 11 | Call timeout (~30s) | CallKit unanswered; backend missed |
| 12 | Caller cancels | CallKit dismisses |
| 13 | Recipient already in a call | Caller sees busy; CallKit ends |

Also check speaker, mute, Bluetooth headset if available, and that audio stops cleanly when the call ends.

## 8. Production verification

- [ ] APNs Auth Key is the production/sandbox key you intend
- [ ] `APNS_PRODUCTION` matches the build (`false` for Xcode debug, `true` for TestFlight/App Store)
- [ ] `aps-environment` matches that build
- [ ] VoIP token appears in `voip_device_tokens` after login on an iPhone
- [ ] Backend logs a 200 from APNs when a call is initiated
- [ ] Invalid tokens are deleted (`BadDeviceToken` / `Unregistered`)
- [ ] Chat notifications still arrive via FCM on iOS
- [ ] Android incoming-call behavior is unchanged

## Troubleshooting

- **No CallKit UI, app in foreground only:** VoIP token was not stored, or `APNS_*` is missing. Check `PATCH /auth/voip-token` and APNs logs.
- **Push works in debug, not TestFlight:** `APNS_PRODUCTION` is still `false`, or entitlement is still `development`.
- **iOS kills the app after a VoIP push:** every VoIP push must call `reportNewIncomingCall` immediately. Invalid payloads still report a call, then end it.
- **Audio missing after accept:** CallKit activates the session; Flutter then uses `Helper.setAppleAudioConfiguration` (`playAndRecord` + `voiceChat` / `videoChat`).
- **Wrong person receives the call:** confirm the recipient user id has the current device’s VoIP token, not an FCM token in `voip_device_tokens`.
