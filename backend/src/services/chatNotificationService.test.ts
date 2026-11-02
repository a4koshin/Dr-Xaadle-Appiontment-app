import { beforeEach, describe, expect, it, vi } from "vitest";

const deliverPushNotification = vi.fn();

vi.mock("../config/prisma", () => ({
  default: {
    deviceToken: {
      findUnique: vi.fn(),
      findMany: vi.fn(),
      findFirst: vi.fn(),
      create: vi.fn(),
      update: vi.fn(),
      deleteMany: vi.fn(),
    },
    user: {
      findUnique: vi.fn(),
      update: vi.fn(),
    },
    chatMessage: {
      count: vi.fn(),
    },
  },
}));

vi.mock("../lib/fcm", () => ({
  INVALID_FCM_TOKEN_ERRORS: new Set([
    "NotRegistered",
    "InvalidRegistration",
  ]),
  deliverPushNotification: (...args: unknown[]) =>
    deliverPushNotification(...args),
}));

import prisma from "../config/prisma";
import {
  chatNotificationService,
  safeChatNotificationCopy,
} from "./chatNotificationService";

describe("safeChatNotificationCopy", () => {
  it("never includes the medical message body", () => {
    expect(
      safeChatNotificationCopy({
        senderRole: "DOCTOR",
        senderName: "Dr Xaadle",
      }),
    ).toEqual({
      title: "New message from Dr Xaadle",
      body: "You have a new message.",
    });
    expect(
      safeChatNotificationCopy({
        senderRole: "PATIENT",
        senderName: "Amina Ali",
      }).title,
    ).toBe("New message from Amina");
  });
});

describe("chatNotificationService.registerDeviceToken", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(prisma.deviceToken.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.deviceToken.create).mockImplementation(
      async ({ data }) =>
        ({
          id: "device-1",
          ...data,
          createdAt: new Date(),
          updatedAt: new Date(),
          lastUsedAt: new Date(),
        }) as never,
    );
    vi.mocked(prisma.user.update).mockResolvedValue({} as never);
  });

  it("stores multiple devices for the same account", async () => {
    await chatNotificationService.registerDeviceToken("doctor-1", {
      token: "token-phone",
      platform: "ios",
      deviceId: "iphone-1",
    });
    await chatNotificationService.registerDeviceToken("doctor-1", {
      token: "token-tablet",
      platform: "android",
      deviceId: "pixel-1",
    });

    expect(prisma.deviceToken.create).toHaveBeenCalledTimes(2);
    expect(prisma.user.update).toHaveBeenLastCalledWith({
      where: { id: "doctor-1" },
      data: { fcmToken: "token-tablet" },
    });
  });

  it("refreshes the token for an existing deviceId", async () => {
    vi.mocked(prisma.deviceToken.findUnique)
      .mockResolvedValueOnce(null)
      .mockResolvedValueOnce({
        id: "device-1",
        userId: "doctor-1",
        token: "old-token",
        platform: "ios",
        deviceId: "iphone-1",
      } as never);
    vi.mocked(prisma.deviceToken.update).mockResolvedValue({} as never);

    await chatNotificationService.registerDeviceToken("doctor-1", {
      token: "new-token",
      platform: "ios",
      deviceId: "iphone-1",
    });

    expect(prisma.deviceToken.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: "device-1" },
        data: expect.objectContaining({ token: "new-token" }),
      }),
    );
    expect(prisma.deviceToken.create).not.toHaveBeenCalled();
  });
});

describe("chatNotificationService.sendChatNotification", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(prisma.deviceToken.findMany).mockResolvedValue([
      {
        id: "device-1",
        userId: "doctor-1",
        token: "token-phone",
        platform: "ios",
        deviceId: "iphone-1",
        createdAt: new Date(),
        updatedAt: new Date(),
        lastUsedAt: new Date(),
      },
    ] as never);
    vi.mocked(prisma.chatMessage.count).mockResolvedValue(2);
    deliverPushNotification.mockResolvedValue({ ok: true });
  });

  it("skips FCM when the recipient is viewing the conversation", async () => {
    const result = await chatNotificationService.sendChatNotification({
      recipientId: "doctor-1",
      senderId: "patient-1",
      senderRole: "PATIENT",
      senderName: "Amina",
      conversationId: "patient-1",
      appointmentId: "appt-1",
      messageId: "msg-1",
      recipientIsViewing: true,
    });

    expect(result).toEqual({ sent: 0, skipped: true });
    expect(deliverPushNotification).not.toHaveBeenCalled();
  });

  it("skips FCM when the recipient is online on the chat socket", async () => {
    const result = await chatNotificationService.sendChatNotification({
      recipientId: "doctor-1",
      senderId: "patient-1",
      senderRole: "PATIENT",
      senderName: "Amina",
      conversationId: "patient-1",
      appointmentId: "appt-1",
      messageId: "msg-1",
      recipientIsViewing: false,
      recipientOnline: true,
    });

    expect(result).toEqual({ sent: 0, skipped: true });
    expect(deliverPushNotification).not.toHaveBeenCalled();
  });

  it("sends a safe payload to every registered device", async () => {
    const result = await chatNotificationService.sendChatNotification({
      recipientId: "doctor-1",
      senderId: "patient-1",
      senderRole: "PATIENT",
      senderName: "Amina Ali",
      conversationId: "patient-1",
      appointmentId: "appt-1",
      messageId: "msg-1",
      recipientIsViewing: false,
    });

    expect(result).toEqual({ sent: 1, skipped: false });
    expect(deliverPushNotification).toHaveBeenCalledWith(
      expect.objectContaining({
        token: "token-phone",
        title: "New message from Amina",
        body: "You have a new message.",
        badge: 2,
        data: {
          type: "chat_message",
          conversationId: "patient-1",
          messageId: "msg-1",
          senderId: "patient-1",
          appointmentId: "appt-1",
        },
      }),
    );
    const data = deliverPushNotification.mock.calls[0][0].data as Record<
      string,
      string
    >;
    expect(data).not.toHaveProperty("message");
  });

  it("removes invalid or expired FCM tokens", async () => {
    deliverPushNotification.mockResolvedValue({
      ok: false,
      error: "NotRegistered",
    });
    vi.mocked(prisma.deviceToken.findUnique).mockResolvedValue({
      userId: "doctor-1",
    } as never);
    vi.mocked(prisma.deviceToken.deleteMany).mockResolvedValue({
      count: 1,
    } as never);
    vi.mocked(prisma.deviceToken.findFirst).mockResolvedValue(null);
    vi.mocked(prisma.user.update).mockResolvedValue({} as never);

    await chatNotificationService.sendChatNotification({
      recipientId: "doctor-1",
      senderId: "patient-1",
      senderRole: "PATIENT",
      senderName: "Amina",
      conversationId: "patient-1",
      appointmentId: "appt-1",
      messageId: "msg-1",
      recipientIsViewing: false,
    });

    expect(prisma.deviceToken.deleteMany).toHaveBeenCalledWith({
      where: { token: "token-phone" },
    });
  });
});
