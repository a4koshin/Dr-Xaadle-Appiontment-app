# Communication system audit

Date: 2026-08-31  
Scope: real-time chat, FCM chat push, presence/receipts, WebRTC audio/video, Android incoming calls, iOS PushKit/CallKit.

This audit inspected Flutter, backend, Prisma, Socket.IO, FCM, APNs/PushKit, CallKit, and native Android/iOS incoming-call code. Security holes that could be fixed without adding product features were patched in the same change.

---

## Architecture (verified)

```text
Flutter
   |
   | REST (JWT) + Socket.IO
   |
Backend
   ├── PostgreSQL (Prisma)
   ├── Socket.IO
   │     ├── /chat          JWT  — chat, presence, typing, receipts
   │     ├── /call          JWT  — WebRTC signaling
   │     └── / (default)     JWT  — legacy Agora visit-call signaling
   ├── FCM
   │     ├── chat alerts (iOS + Android)
   │     └── Android incoming-call data-only
   └── APNs VoIP (topic {bundleId}.voip)
          └── iOS PushKit → CallKit → Flutter WebRTC

WebRTC media
   └── STUN (always) / TURN (env, attached on call:ring / call:accept)
```

**Two call products still coexist** (not duplicates of the same stack):

| Product | When | Media | Incoming UI |
|---------|------|--------|-------------|
| Visit video | Appointment home / `/calls/:appointmentId` | Agora | `IncomingCallOverlay` |
| Chat audio/video | Chat header / `/audio-call` `/video-call` | WebRTC | CallKit / Android FSI + `IncomingAudioCallOverlay` |

That split is intentional for the current product, but it is easy to confuse in QA. There must not be a third signaling path; none was found beyond these two.

---

## Implemented features

| Area | Status in source |
|------|-----------------|
| Chat create / persist / Socket.IO delivery | Yes |
| `clientMessageId` idempotency | Unique `(senderId, clientMessageId)` |
| Delivered / read / unread | Yes |
| Typing (throttled on client, 6s idle clear on server) | Yes |
| Presence (`lastSeen` + in-memory online) | Yes |
| Reconnect sync (`since`) | Yes |
| Offline send via REST | Yes; REST now also emits `new-message` |
| Chat FCM (safe copy, no message body) | Yes |
| FCM token register / refresh | Yes |
| Multi-device tokens | `device_tokens` |
| Invalid FCM/APNs token cleanup | Yes |
| WebRTC audio + video (offer/answer/ICE) | Yes |
| Ring / accept / decline / busy / cancel / timeout / missed | Yes |
| Android FCM data-only + FSI + FGS | Yes |
| iOS PushKit + CallKit | Yes |
| VoIP tokens separate from FCM | Yes |

---

## Verified in automated tests

Backend `npx vitest run` and Flutter `flutter test` cover:

- Chat access for patients, idempotency, receipts, presence, typing throttle
- Safe chat / incoming-call payloads (no diagnosis/prescription text)
- WebRTC signaling state machine (busy, missed, native hydrate)
- Android/iOS native event name mapping
- Socket JWT rejection when token is missing
- Handshake token vs `Authorization` header
- VoIP payload shape, ICE STUN/TURN construction, APNs payload hygiene

---

## Security issues

### Fixed in this audit

1. **Unauthenticated default Socket.IO namespace**  
   `join-user-room` previously trusted a client `userId`, so anyone could join `user:{victim}` and receive or spoof Agora visit-call events. The default namespace now requires a JWT. Room membership uses `socket.data.userId` from the token. Flutter sends `auth.token` on that connection.

2. **Spoofed Agora caller identity**  
   `initiate-call` ignored JWT and could use `payload.doctorId`. Identity is now the authenticated user; only `DOCTOR` can initiate; display name comes from the user row, not the payload.

3. **Agora accept/reject/cancel/end without appointment checks**  
   Accept/reject now require the JWT user to be the appointment patient. Cancel requires doctor role. End requires the actor to be the patient or a doctor.

4. **WebRTC `call:busy` trusted client `callerId`/`receiverId`**  
   Busy now loads the call by `callId` and `assertCallParticipant` against the JWT user.

5. **Default JWT secrets in production**  
   `assertProductionSecrets()` refuses to boot if `NODE_ENV=production` and `JWT_SECRET` / `JWT_REFRESH_SECRET` are missing or still the placeholders.

6. **REST chat did not fan out on `/chat`**  
   Offline/REST sends now emit `new-message` so other devices stay in sync.

7. **System back left WebRTC calls live**  
   Audio/video screens use `PopScope` and hang up / cancel before leaving.

8. **`CallProvider.disconnectSocket()` tore down chat and WebRTC sockets**  
   It now disconnects only the Agora (default-namespace) socket.

9. **Android `incoming_call_ended` never reached Flutter**  
   Native now emits `ended` with `callId`. Flutter matches on `callId` even if the rest of the payload is incomplete.

10. **Flutter recreated the Android incoming-call notification channel with sound**  
    That could override the native silent high-priority channel. Flutter no longer creates `dr_xaadle_incoming_calls`.

### Remaining (not changed — product or infra)

| Issue | Severity | Notes |
|-------|----------|--------|
| Any `DOCTOR` can open any patient's chat | High if multi-doctor | Appointments have no `doctorId`. The app uses `findFirst({ role: DOCTOR })`. Correct for a single-clinic doctor; unsafe if more doctors are added. |
| Static TURN username/password on authenticated ICE | Medium | `GET /api/calls/ice-servers` is JWT-gated but returns long-lived TURN secrets. Time-limited REST credentials would be a new feature. |
| Socket.IO CORS `origin: "*"` | Low–medium | Needed for mobile clients; Express CORS is localhost-only. |
| JWTs copied into Android SharedPreferences / iOS UserDefaults | Medium | Required so native decline/busy works when Flutter is dead. Prefer encrypted prefs / Keychain later. |
| `usesCleartextTraffic` / `NSAllowsArbitraryLoads` | High for store | Dev LAN API. Must be removed for production HTTPS. |
| FCM HTTP legacy API (`fcm.googleapis.com/fcm/send`) | Medium | Deprecated by Google; migrate to HTTP v1. |
| Device token row reassigned on register | Low | Standard “this device now belongs to this user” behavior. |
| Cleartext API URL in `AppConfig.physicalDeviceBaseUrl` | Dev only | |

Sender IDs on `/chat` and `/call` were already taken from JWT, not the client body.

Push payloads (chat and incoming call) do not include diagnosis, prescription, or medical history.

---

## Chat verification

| Check | Result |
|-------|--------|
| Create + persist | Pass |
| Real-time delivery | Pass on socket; REST fan-out was missing, now fixed |
| Ordering | Client sorts by `createdAt` |
| Idempotency | Pass |
| Delivered / read / unread | Pass |
| Typing | Pass; every typing event hits `assertChatAccess` (DB) |
| Presence | Process-local; wrong under multiple API instances |
| Reconnect sync | Pass |
| Duplicate prevention | Pass for `clientMessageId` |
| Unauthorized patient chat | Blocked |
| Unauthorized doctor (other doctor's patient) | **Not blocked** (no appointment.doctorId) |

---

## Push verification

| Check | Result |
|-------|--------|
| Register / refresh | Pass |
| Unregister on logout | Backend logout deletes FCM by `deviceId`; VoIP by `deviceId` |
| Multiple devices | Pass |
| Invalid token cleanup | Pass |
| Foreground chat | Socket path; FCM skipped when viewing |
| Background / terminated | Relies on FCM; **not physically verified here** |
| Tap → chat | Pass |
| Incoming-call tap on FCM | Intentionally ignored (native handles calls) |
| Duplicate chat alerts | Mitigated when app backgrounded (`soundOnly` / skip) |
| `onTokenRefresh` never cancelled | Leak if `initialize()` ran twice (app-lifetime singleton today) |

---

## Audio / video call verification

| Check | Result |
|-------|--------|
| Initiate / ring / accept / decline / busy / cancel / timeout / missed | Implemented + unit-tested |
| Offer / answer / ICE | Pass (signaling tests; media not unit-tested) |
| Connected / reconnecting | Signaling only; no SDP rollback |
| Camera / mic permissions | Requested on screens |
| Local preview / remote video / mute / camera toggle / switch / speaker | Implemented on `VideoCallScreen` |
| Timer | Pass |
| Cleanup | Hang-up now on back; `WebrtcAudioSession.dispose` stops tracks |
| Disconnect while connected | Does not auto-end the DB call (orphan `connected` possible) |
| Payment/approval | Agora visit path requires APPROVED + paid; WebRTC chat calls do not |

---

## Android verification (source only)

Implemented: data-only FCM, high-priority channel, full-screen intent, FGS `shortService`, lock-screen flags, accept/decline, busy, 30s timeout, `POST /calls/:id/respond`.

**Not claimed verified on a device in this audit:** locked screen, terminated process, OEM battery restrictions, Android 14+ FSI after the user disables full-screen intents (plugin can open settings; the app never prompts).

Release signing is still debug.

---

## iOS verification (source only)

Implemented: PushKit at launch, immediate CallKit report (including invalid payload then end), answer/decline/end, VoIP token upload, `UIBackgroundModes` audio+voip+remote-notification, `aps-environment`, Flutter events.

**Not claimed verified:** lock screen, terminated app, TestFlight/production APNs. Simulator cannot receive VoIP.

`Runner.entitlements` is `development`. Production needs `aps-environment=production` and `APNS_PRODUCTION=true`.

---

## Performance

| Issue | Impact |
|-------|--------|
| Typing → `assertChatAccess` every event | Extra appointment queries |
| Presence + ring timers in process memory | Breaks with more than one Node process |
| `findActiveCallForUser` without composite participant index | Extra scans as `calls` grow |
| Doctor conversation list loads all chat-eligible appointments | Fine for one doctor; not for a marketplace |
| FCM `onTokenRefresh` / `onMessage` never cancelled | Low (singleton) |

---

## Failed tests / builds

| Command | Result |
|---------|--------|
| Backend `npx vitest run` (`npm test`) | **74 passed** |
| Backend `npx tsc --noEmit` | Pass (no `npm run lint` script) |
| `flutter test` | **28 passed** |
| `flutter analyze` | 3 **info** findings remain (pre-existing `app_config` nullable, Google button underscores). Agora `CallScreen` async `BuildContext` warning was fixed. |
| `dart format` | Applied to files changed in this audit; full-tree `--set-exit-if-changed .` was not run (would reformat unrelated files) |
| `flutter build apk` | Not run in this pass (lengthy native compile) |
| iOS `flutter build ios` | Not completed (`pod install` previously hung downloading WebRTC-SDK) |

---

## Production blockers

1. Set strong `JWT_SECRET` / `JWT_REFRESH_SECRET` (server now refuses defaults in production).
2. `FIREBASE_SERVER_KEY` or chat + Android incoming-call push are silent no-ops.
3. APNs `.p8` + Key ID + Team ID + matching `APNS_PRODUCTION` / `aps-environment`.
4. TURN for cellular NAT; credentials must not be committed.
5. Prisma migrations including `voip_device_tokens`, `device_tokens`, chat receipt fields, `audio_calls`.
6. HTTPS; disable cleartext ATS / `usesCleartextTraffic`.
7. Android release keystore; iOS distribution profile.
8. Physical-device matrix for both native incoming-call paths (see `Application/android/INCOMING_CALL.md` and `Application/ios/VOIP_CALLKIT.md`).
9. If more than one doctor is added: add `appointment.doctorId` (or equivalent) and enforce it on chat and calls.

---

## Recommended follow-ups (do not treat as done)

- Collapse Agora visit video onto the WebRTC stack, or document two products clearly in the UI.
- Ephemeral TURN (coturn REST).
- FCM HTTP v1.
- Prompt for Android 14 full-screen intent when `canUseFullScreenIntent()` is false.
- End connected WebRTC calls on socket disconnect after a grace period.
- Horizontal-scale presence (Redis) and ring timers.
- Encrypted native session storage.
- Store CallKit/PushKit tokens in Keychain.

---

## Code quality fixes included with this audit

- JWT on default Socket.IO namespace; Flutter sends the access token.
- Agora visit-call events no longer trust client user ids.
- WebRTC busy uses JWT + `callId`.
- Production secret boot check.
- REST chat emits `new-message`.
- WebRTC screens hang up on back.
- Agora disconnect no longer kills chat/WebRTC sockets.
- Android missed/cancel FCM notifies Flutter.
- Flutter no longer overwrites the native incoming-call notification channel.
