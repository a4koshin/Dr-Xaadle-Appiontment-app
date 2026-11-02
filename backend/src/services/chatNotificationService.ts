import prisma from "../config/prisma";
import {
  deliverPushNotification,
  INVALID_FCM_TOKEN_ERRORS,
} from "../lib/fcm";

export type DevicePlatform = "ios" | "android";

export type ChatNotificationInput = {
  recipientId: string;
  senderId: string;
  senderRole: string;
  senderName: string;
  conversationId: string;
  appointmentId: string;
  messageId: string;
  recipientIsViewing: boolean;
  /** When true, the recipient has a live /chat socket — client handles alerts. */
  recipientOnline?: boolean;
};

const PLATFORMS = new Set<DevicePlatform>(["ios", "android"]);

export function normalizePlatform(value: unknown): DevicePlatform {
  if (value === "ios" || value === "android") {
    return value;
  }
  return "android";
}

export function safeChatNotificationCopy(input: {
  senderRole: string;
  senderName?: string | null;
}): { title: string; body: string } {
  const body = "You have a new message.";
  if (input.senderRole === "DOCTOR") {
    return { title: "New message from Dr Xaadle", body };
  }
  const firstName = input.senderName?.trim().split(/\s+/)[0];
  if (firstName) {
    return { title: `New message from ${firstName}`, body };
  }
  return { title: "New message", body };
}

export const chatNotificationService = {
  registerDeviceToken: async (
    userId: string,
    input: { token: string; platform?: string; deviceId?: string },
  ) => {
    const token = input.token.trim();
    if (!token) {
      throw new Error("FCM token is required.");
    }

    const platform = normalizePlatform(input.platform);
    const deviceId = input.deviceId?.trim() || token.slice(-24);

    const existingByToken = await prisma.deviceToken.findUnique({
      where: { token },
    });
    if (existingByToken) {
      const updated = await prisma.deviceToken.update({
        where: { id: existingByToken.id },
        data: {
          userId,
          platform,
          deviceId,
          lastUsedAt: new Date(),
        },
      });
      await prisma.user.update({
        where: { id: userId },
        data: { fcmToken: token },
      });
      return updated;
    }

    const existingByDevice = await prisma.deviceToken.findUnique({
      where: { userId_deviceId: { userId, deviceId } },
    });
    if (existingByDevice) {
      const updated = await prisma.deviceToken.update({
        where: { id: existingByDevice.id },
        data: {
          token,
          platform,
          lastUsedAt: new Date(),
        },
      });
      await prisma.user.update({
        where: { id: userId },
        data: { fcmToken: token },
      });
      return updated;
    }

    const created = await prisma.deviceToken.create({
      data: {
        userId,
        token,
        platform,
        deviceId,
      },
    });
    await prisma.user.update({
      where: { id: userId },
      data: { fcmToken: token },
    });
    return created;
  },

  unregisterDeviceToken: async (
    userId: string,
    input: { token?: string; deviceId?: string } = {},
  ) => {
    const token = input.token?.trim();
    const deviceId = input.deviceId?.trim();

    if (token) {
      await prisma.deviceToken.deleteMany({
        where: { userId, token },
      });
    } else if (deviceId) {
      await prisma.deviceToken.deleteMany({
        where: { userId, deviceId },
      });
    }

    await syncLegacyUserToken(userId);
  },

  unregisterAllDeviceTokens: async (userId: string) => {
    await prisma.deviceToken.deleteMany({ where: { userId } });
    await prisma.user.update({
      where: { id: userId },
      data: { fcmToken: null },
    });
  },

  removeInvalidToken: async (token: string) => {
    const trimmed = token.trim();
    if (!trimmed) {
      return;
    }
    const existing = await prisma.deviceToken.findUnique({
      where: { token: trimmed },
      select: { userId: true },
    });
    await prisma.deviceToken.deleteMany({ where: { token: trimmed } });
    if (existing) {
      await syncLegacyUserToken(existing.userId);
    }
  },

  sendChatNotification: async (input: ChatNotificationInput) => {
    if (input.recipientIsViewing || input.recipientId === input.senderId) {
      return { sent: 0, skipped: true as const };
    }
    // Online recipients get the message over the socket and show an in-app
    // banner or local notification. Push is reserved for offline / killed apps.
    if (input.recipientOnline) {
      return { sent: 0, skipped: true as const };
    }

    const registered = await prisma.deviceToken.findMany({
      where: { userId: input.recipientId },
      select: { token: true },
    });
    const tokens = registered.map((device) => device.token);

    if (tokens.length === 0) {
      const fallback = await prisma.user.findUnique({
        where: { id: input.recipientId },
        select: { fcmToken: true },
      });
      if (fallback?.fcmToken) {
        tokens.push(fallback.fcmToken);
      }
    }

    if (tokens.length === 0) {
      return { sent: 0, skipped: false as const };
    }

    const copy = safeChatNotificationCopy({
      senderRole: input.senderRole,
      senderName: input.senderName,
    });
    const unreadCount = await prisma.chatMessage.count({
      where: { receiverId: input.recipientId, isRead: false },
    });

    const data = {
      type: "chat_message",
      conversationId: input.conversationId,
      messageId: input.messageId,
      senderId: input.senderId,
      appointmentId: input.appointmentId,
    };

    let sent = 0;
    for (const token of tokens) {
      const result = await deliverPushNotification({
        token,
        title: copy.title,
        body: copy.body,
        badge: unreadCount,
        data,
      });
      if (result.ok) {
        sent += 1;
        continue;
      }
      if (result.error && INVALID_FCM_TOKEN_ERRORS.has(result.error)) {
        await chatNotificationService.removeInvalidToken(token);
      }
    }

    return { sent, skipped: false as const };
  },
};

async function syncLegacyUserToken(userId: string) {
  const remaining = await prisma.deviceToken.findFirst({
    where: { userId },
    orderBy: { lastUsedAt: "desc" },
    select: { token: true },
  });
  await prisma.user.update({
    where: { id: userId },
    data: { fcmToken: remaining?.token ?? null },
  });
}

export const DEVICE_PLATFORMS = PLATFORMS;
