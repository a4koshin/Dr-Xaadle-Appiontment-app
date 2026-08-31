# WebRTC diagnostic report

**Status:** Investigation only. The media path is **not** fixed in this task.

Incoming-call UI (socket overlay, Android full-screen, CallKit) works. After Accept, audio/video does not establish. Diagnostics added: `[WEBRTC]` logs (no tokens, SDP bodies, ICE candidate strings, or medical content).

Physical two-device matrix (Patient ↔ Doctor, Wi-Fi ↔ Wi-Fi, Wi-Fi ↔ cellular) was **not** executed in this environment. The failure point below is from the Flutter/backend signaling code. Device logs should confirm it.

---

## Exact point where audio fails

**Stops after Accept, before a complete offer/answer exchange.**

Successful through:

1. Caller `call:initiate`
2. Backend `call:ring` + FCM / VoIP / in-app overlay
3. Recipient sees incoming UI
4. Recipient Accept → `call:accept` + Flutter `AudioCallScreen` / `VideoCallScreen`
5. Callee `RTCPeerConnection` created
6. Local mic `getUserMedia` + audio track added

**Fails here:** callee never applies a remote offer (log: `callee waiting for offer`). Caller already sent `call:offer` during **ringing**, not after `call:accept`, and never sends it again.

So:

- Caller: local offer set, waiting for answer that never comes
- Callee: PeerConnection up, no `setRemoteDescription(offer)`, no answer
- ICE cannot finish
- `onTrack` never fires

Video fails at the **same SDP step**. Camera/local preview can still work (local GUM only).

---

## Last successful vs expected states

| Area | Last successful | After Accept (broken native/cold-start path) |
|------|-----------------|-----------------------------------------------|
| Signaling (app) | `ringing` → `connecting` | Stays `connecting` |
| SDP caller | `createOffer` + `setLocalDescription` | No remote answer |
| SDP callee | Local PC + media only | No remote offer |
| ICE | Caller may gather candidates | Callee has no remote description; ICE not established |
| Peer connection | `new` / `connecting` | Not `connected` |
| Remote track | — | Not received |
| Local media | Mic (and camera for video) acquired | OK |
| STUN | `stun:stun.l.google.com:19302` is supplied | Used |
| TURN | Not configured | Missing (secondary, especially cellular) |

---

## Trace

### Audio

```
caller startOutgoing
→ call:initiate
→ backend call:ring (both user rooms)
→ caller AudioCallScreen already open
→ caller PC + GUM
→ caller createOffer / setLocal / call:offer     ← TOO EARLY (status still calling)
→ callee Accept (overlay or native)
→ call:accept
→ callee screen + PC + GUM
→ callee takePendingOffer() == null
→ STOP
```

### Video

Same signaling. Extra: local renderer can show local camera; remote `RTCVideoRenderer` stays empty because `onTrack` never runs (or, if ICE ever connected, unified-plan `event.streams` can be empty — secondary).

---

## PeerConnection

- One `WebrtcAudioSession` / one `RTCPeerConnection` per call screen.
- `start()` disposes the previous PC first.
- `iceServers` from ring/accept envelope, else `GET /calls/ice-servers`, else hardcoded STUN.
- STUN is included. TURN is omitted (`TURN_URL` / username / credential empty).
- Offerer = caller. Answerer = callee. Backend enforces that.

---

## Local media

Audio: microphone permission on the screen, `getUserMedia({audio: true, video: false})`, tracks `addTrack`’d.

Video: mic + camera, audio + video tracks added, local `RTCVideoRenderer.srcObject` set.

This is not the primary accept failure. If GUM fails, logs show `Could not start the microphone/camera` and `notifyFailed`.

---

## SDP order (actual vs required)

**Required:** offer after accept.

**Actual caller:** `createOffer` → `setLocal` → `sendOffer` as soon as `activeCall != null` (on `call:ring`), with `_offerSent` blocking a retry. `_onAccept` only sets `connecting`.

**Callee:** `takePendingOffer()` → `setRemote` → `createAnswer` → `setLocal` → `sendAnswer`. If the offer never arrived, this never runs.

**Caller:** `takePendingAnswer()` → `setRemote`. Never runs without an answer.

Event names match (`call:offer` / `call:answer`). `callId` in envelopes is `call.id`.

### Races

1. **Highest:** Offer sent on ring; Socket.IO does not replay. Native/cold-start callee is not on `/call` yet → offer lost forever.
2. **High:** `_onOffer` / `_onIce` require `_isCurrentCall`. If `activeCall` is not set yet, SDP/ICE are dropped (`offer dropped (no matching activeCall)`).
3. **Medium:** `takePendingOffer()` clears SDP before `createAnswer` succeeds. A throw leaves `_answerSent == false` and no offer to retry.

---

## ICE

- `onIceCandidate` → `call:ice-candidate` with `{candidate, sdpMid, sdpMLineIndex}`.
- Session queues ICE until remote description is set.
- Provider also queues `pendingIce`.
- Candidates that arrive before `activeCall` are **dropped**, not queued by `callId`.
- `addIceCandidate` errors are now logged (`[WEBRTC] addIceCandidate failed`).
- Backend ICE that fails `assertCallParticipant` is not forwarded (now logged).

---

## Socket.IO

Namespace: `${socketUrl}/call`. JWT on the namespace. Rooms: `user:${userId}`.

| Flutter emit | Backend | Flutter listen |
|--------------|---------|----------------|
| `call:initiate` | ring both sides | `call:ring` |
| `call:accept` | both sides | `call:accept` |
| `call:offer` | → receiver | `call:offer` |
| `call:answer` | → caller | `call:answer` |
| `call:ice-candidate` | → other party | `call:ice-candidate` |
| `call:connected` | both | `call:connected` |

No event-name mismatch. `emitAudioCall` is a no-op if `_audioCallSocket` is null (offer/ICE lost; accept is deferred via `_pendingNativeAccept`).

---

## Remote tracks

- `onTrack` only assigns a remote stream if `event.streams.isNotEmpty`.
- Audio screen does not attach a renderer (remote audio uses the PC).
- Video assigns `RTCVideoRenderer.srcObject` in `onRemoteStream`.
- Renderers are initialized in `initState` and cleared in `dispose`.

If SDP ever succeeds, empty unified-plan `streams` would still hide remote video.

---

## Native Accept → WebRTC

**CallKit and Android Accept do start WebRTC.** They do not only dismiss UI.

- iOS: CallKit answer → `emitAccepted` → Flutter `_joinAccepted` → `applyIncomingFromNative` → `acceptIncomingFromNative` (`call:accept`) → `goAudioCall` / `goVideoCall`.
- Android: same `_joinAccepted` path.
- In-app overlay: `acceptIncoming()` + navigate.

The bug is that **the offer was already sent (and often already dropped) before that WebRTC session exists.** Do not rewrite CallKit/PushKit for this.

---

## STUN / TURN

- STUN: `stun:stun.l.google.com:19302` (env + client fallback). Present.
- TURN: not configured. Do not invent credentials. Cellular / symmetric NAT can fail ICE **after** SDP works. Treat as secondary until offer/answer is visible in `[WEBRTC]` logs.

---

## How to confirm on two devices

Watch `flutter run` / Xcode / Logcat for `[WEBRTC]`.

**This diagnosis is confirmed if the callee shows:**

- `native accept starting WebRTC` or `call:accept sent`
- `peer connection created`
- `local media acquired`
- `callee waiting for offer`
- **no** `offer received` / `callee creating answer`

**Caller typically shows:**

- `caller creating offer` with `status=calling`
- `offer sent`
- **no** `answer received`

**In-app, both apps already in foreground:** offer may arrive (`offer received` then `callee creating answer`). If ICE still dies, check `ICE connection state` and `turn=false`.

---

## Suspected root cause

The caller sends the WebRTC offer on **`call:ring`**, not on **`call:accept`**, and never re-offers. Socket.IO does not buffer. A recipient who accepts from CallKit, Android incoming UI, or a cold start never receives SDP, so the PeerConnection never answers.

CallKit / Android incoming UI are not the primary defect.

---

## Recommended fix (not done here)

1. Send `createOffer` / `call:offer` only when status is `connecting` (after `call:accept`). Optionally send once more on accept if an offer was already sent.
2. Buffer unmatched `call:offer` / `call:ice-candidate` by `callId` until `activeCall` is set. Do not drop them.
3. Do not clear `pendingOfferSdp` until `createAnswer` succeeds.
4. In `onTrack`, if `event.streams` is empty, wrap `event.track` in a `MediaStream` and attach that (video renderer).
5. After SDP works on Wi-Fi, add real TURN for Wi-Fi ↔ cellular. Do not invent TURN credentials.

---

## Diagnostics added

Prefix: `[WEBRTC]`. Safe metadata only.

Flutter: `webrtc_log.dart`, session, `AudioCallProvider`, audio/video screens, native `_joinAccepted`.

Backend: ring / accept / offer / answer / ICE forwarded (SDP length only).

---

## Device test matrix

Not run in this investigation (no two authenticated app sessions operated end-to-end).

| # | Scenario | Result |
|---|----------|--------|
| 1 | Patient → Doctor audio | Not executed |
| 2 | Doctor → Patient audio | Not executed |
| 3 | Patient → Doctor video | Not executed |
| 4 | Doctor → Patient video | Not executed |
| Wi-Fi ↔ Wi-Fi | — | Not executed |
| Wi-Fi ↔ mobile data | — | Not executed |

After the next `flutter run` on two phones, compare logs to the “How to confirm” section above.
