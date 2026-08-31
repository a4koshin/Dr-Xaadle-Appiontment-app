import { beforeEach, describe, expect, it, vi } from "vitest";

vi.mock("../config/prisma", () => ({
  default: {
    deviceToken: { findMany: vi.fn() },
    user: { findUnique: vi.fn() },
  },
}));

vi.mock("../lib/fcm", async () => {
  const actual = await vi.importActual<typeof import("../lib/fcm")>("../lib/fcm");
  return {
    ...actual,
    sendAndroidIncomingCallPush: vi.fn(),
    sendAndroidIncomingCallEndedPush: vi.fn(),
  };
});

vi.mock("../lib/apnsVoip", async () => {
  const actual = await vi.importActual<typeof import("../lib/apnsVoip")>(
    "../lib/apnsVoip",
  );
  return {
    ...actual,
    sendVoipPush: vi.fn(),
  };
});

vi.mock("./chatNotificationService", () => ({
  chatNotificationService: {
    removeInvalidToken: vi.fn(),
  },
}));

vi.mock("./voipTokenService", () => ({
  voipTokenService: {
    listTokens: vi.fn(),
    removeInvalidToken: vi.fn(),
  },
}));

import prisma from "../config/prisma";
import { sendAndroidIncomingCallPush } from "../lib/fcm";
import { sendVoipPush } from "../lib/apnsVoip";
import { callNotificationService } from "./callNotificationService";
import { voipTokenService } from "./voipTokenService";

describe("callNotificationService.notifyIncoming", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(sendAndroidIncomingCallPush).mockResolvedValue({ ok: true });
    vi.mocked(sendVoipPush).mockResolvedValue({ ok: true });
    vi.mocked(voipTokenService.listTokens).mockResolvedValue([]);
  });

  it("sends a data-only incoming_call push to Android devices", async () => {
    vi.mocked(prisma.deviceToken.findMany).mockResolvedValue([
      { token: "android-token" },
    ] as never);

    const result = await callNotificationService.notifyIncoming({
      callId: "call_123",
      callerId: "user_123",
      callerName: "Dr Xaadle",
      callType: "video",
      receiverId: "patient-1",
      appointmentId: "appt-1",
    });

    expect(result.sent).toBe(1);
    expect(sendAndroidIncomingCallPush).toHaveBeenCalledWith(
      "android-token",
      expect.objectContaining({
        callId: "call_123",
        callerName: "Dr Xaadle",
        callType: "video",
        receiverId: "patient-1",
      }),
    );
    expect(sendVoipPush).not.toHaveBeenCalled();
  });

  it("sends a VoIP push to iOS devices without using FCM", async () => {
    vi.mocked(prisma.deviceToken.findMany).mockResolvedValue([]);
    vi.mocked(prisma.user.findUnique).mockResolvedValue({ fcmToken: null } as never);
    vi.mocked(voipTokenService.listTokens).mockResolvedValue(["voip-token"]);

    const result = await callNotificationService.notifyIncoming({
      callId: "call_123",
      callerId: "user_123",
      callerName: "Dr Xaadle",
      callType: "audio",
      receiverId: "patient-1",
      appointmentId: "appt-1",
    });

    expect(result.sent).toBe(1);
    expect(sendVoipPush).toHaveBeenCalledWith(
      "voip-token",
      expect.objectContaining({
        callId: "call_123",
        callType: "audio",
      }),
    );
    expect(sendAndroidIncomingCallPush).not.toHaveBeenCalled();
  });
});
