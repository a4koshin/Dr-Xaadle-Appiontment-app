# iOS VoIP push (incoming calls)

iOS incoming calls use APNs VoIP (`apns-push-type: voip`), not FCM. FCM remains for chat on iOS and for Android incoming calls.

Setup, Xcode capabilities, entitlements, and the physical-device checklist are in [`Application/ios/VOIP_CALLKIT.md`](../../Application/ios/VOIP_CALLKIT.md).

Backend pieces:

- `PATCH /api/auth/voip-token` / `DELETE /api/auth/voip-token`
- Table `voip_device_tokens` (not `device_tokens`)
- `APNS_KEY_ID`, `APNS_TEAM_ID`, `APNS_BUNDLE_ID`, `APNS_KEY_P8`, `APNS_PRODUCTION`
- `callNotificationService.notifyIncoming` sends Android FCM data-only **and** iOS VoIP
- `notifyEnded` is Android-only (a second VoIP push would violate Apple’s “must report a CallKit call” rule)

Payload fields are identifiers and a display name only. Do not add diagnosis, prescription, or medical history.
