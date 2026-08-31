import { describe, expect, it } from "vitest";
import {
  ANDROID_CALL_CHANNEL_ID,
  ANDROID_CHAT_CHANNEL_ID,
  ANDROID_LEGACY_ALERTS_CHANNEL_ID,
  buildAndroidIncomingCallData,
} from "./fcm";

describe("chat FCM sound", () => {
  it("posts chat alerts on a versioned channel with the OS default sound", () => {
    expect(ANDROID_CHAT_CHANNEL_ID).toBe("dr_xaadle_messages_v2");
    expect(ANDROID_CHAT_CHANNEL_ID).not.toBe(ANDROID_LEGACY_ALERTS_CHANNEL_ID);
    expect(ANDROID_CALL_CHANNEL_ID).toBe("dr_xaadle_incoming_calls");
  });
});

describe("Android incoming call FCM payload", () => {
  it("uses the safe public fields without medical copy", () => {
    const data = buildAndroidIncomingCallData({
      callId: "call_123",
      callerId: "user_123",
      callerName: "Dr Xaadle",
      callType: "video",
      receiverId: "patient-1",
      appointmentId: "appt-1",
    });

    expect(data).toMatchObject({
      type: "incoming_call",
      callId: "call_123",
      callerId: "user_123",
      callerName: "Dr Xaadle",
      callType: "video",
    });
    expect(JSON.stringify(data).toLowerCase()).not.toContain("diagnos");
    expect(JSON.stringify(data).toLowerCase()).not.toContain("prescription");
    expect(data).not.toHaveProperty("notification");
  });
});
