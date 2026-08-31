import prisma from "../config/prisma";
import {
  INVALID_FCM_TOKEN_ERRORS,
  sendAndroidIncomingCallEndedPush,
  sendAndroidIncomingCallPush,
  type WebRtcIncomingCallPush,
} from "../lib/fcm";
import { isInvalidApnsReason, sendVoipPush } from "../lib/apnsVoip";
import { chatNotificationService } from "./chatNotificationService";
import { voipTokenService } from "./voipTokenService";

async function androidTokensForUser(userId: string): Promise<string[]> {
  const registered = await prisma.deviceToken.findMany({
    where: { userId, platform: "android" },
    select: { token: true },
  });
  const tokens = registered.map((device) => device.token);
  if (tokens.length > 0) {
    return [...new Set(tokens)];
  }

  const fallback = await prisma.user.findUnique({
    where: { id: userId },
    select: { fcmToken: true },
  });
  return fallback?.fcmToken ? [fallback.fcmToken] : [];
}

async function deliverToAndroid(
  userId: string,
  send: (token: string) => Promise<{ ok: boolean; error?: string }>,
) {
  const tokens = await androidTokensForUser(userId);
  let sent = 0;
  for (const token of tokens) {
    const result = await send(token);
    if (result.ok) {
      sent += 1;
      continue;
    }
    if (result.error && INVALID_FCM_TOKEN_ERRORS.has(result.error)) {
      await chatNotificationService.removeInvalidToken(token);
    }
  }
  return { sent };
}

async function deliverVoip(userId: string, data: WebRtcIncomingCallPush) {
  const tokens = await voipTokenService.listTokens(userId);
  let sent = 0;
  for (const token of tokens) {
    const result = await sendVoipPush(token, data);
    if (result.ok) {
      sent += 1;
      continue;
    }
    if (isInvalidApnsReason(result.error)) {
      await voipTokenService.removeInvalidToken(token);
    }
  }
  return { sent };
}

export const callNotificationService = {
  notifyIncoming: async (data: WebRtcIncomingCallPush) => {
    const android = await deliverToAndroid(data.receiverId, (token) =>
      sendAndroidIncomingCallPush(token, data),
    );
    const ios = await deliverVoip(data.receiverId, data);
    return { sent: android.sent + ios.sent };
  },

  notifyEnded: async (receiverId: string, callId: string, status: string) => {
    return deliverToAndroid(receiverId, (token) =>
      sendAndroidIncomingCallEndedPush(token, { callId, status }),
    );
  },
};
