import { env } from "../config/env";

interface PushNotificationPayload {
  token: string;
  title: string;
  body: string;
  data?: Record<string, string>;
}

export const FcmTitles = {
  APPOINTMENT_APPROVED: "Appointment Approved ✅",
  APPOINTMENT_DECLINED: "Appointment Declined ❌",
  APPOINTMENT_CANCELLED: "Appointment Cancelled 🚫",
  APPOINTMENT_RESCHEDULED: "Appointment Rescheduled 📅",
  NEW_APPOINTMENT: "New Appointment Booked 📅",
  NEW_CHAT_MESSAGE: "New Message 💬",
  PRESCRIPTION_READY: "Prescription Ready 💊",
  CALL_REMINDER: "Your Call is Starting Soon 📞",
  PAYMENT_CONFIRMED: "Payment Confirmed 🎉",
  PAYMENT_REFUNDED: "Payment Refunded 💸",
  REMINDER_1H: "Appointment in 1 Hour ⏰",
  REMINDER_15M: "Appointment Starting Soon 🔔",
} as const;

export const ANDROID_LEGACY_ALERTS_CHANNEL_ID = "dr_xaadle_alerts";
export const ANDROID_CHAT_CHANNEL_ID = "dr_xaadle_messages_v2";
export const ANDROID_CALL_CHANNEL_ID = "dr_xaadle_incoming_calls";
export const RING_TIMEOUT_MS = 30_000;

export interface IncomingCallPushData {
  appointmentId: string;
  doctorName: string;
  appointmentTime: string;
  callerId: string;
}

export type WebRtcIncomingCallPush = {
  callId: string;
  callerId: string;
  callerName: string;
  callType: "audio" | "video";
  receiverId: string;
  appointmentId: string;
};

export const INVALID_FCM_TOKEN_ERRORS = new Set([
  "NotRegistered",
  "InvalidRegistration",
  "MismatchSenderId",
  "InvalidPackageName",
]);

export type PushDeliveryResult = {
  ok: boolean;
  error?: string;
};

function fcmErrorFromResult(result: {
  results?: Array<{ error?: string }>;
  error?: string;
}): string | undefined {
  return result.results?.[0]?.error ?? result.error;
}

export async function deliverPushNotification(
  payload: PushNotificationPayload & { badge?: number },
): Promise<PushDeliveryResult> {
  if (!env.FIREBASE_SERVER_KEY) {
    console.warn(
      "FCM: FIREBASE_SERVER_KEY not set — skipping push notification",
    );
    return { ok: false };
  }

  try {
    const message = {
      to: payload.token,
      priority: "high",
      notification: {
        title: payload.title,
        body: payload.body,
        sound: "default",
        android_channel_id: ANDROID_CHAT_CHANNEL_ID,
      },
      android: {
        priority: "high",
        notification: {
          channel_id: ANDROID_CHAT_CHANNEL_ID,
          default_sound: true,
          default_vibrate_timings: true,
          visibility: "public",
          notification_priority: "PRIORITY_HIGH",
        },
      },
      apns: {
        headers: {
          "apns-priority": "10",
        },
        payload: {
          aps: {
            alert: {
              title: payload.title,
              body: payload.body,
            },
            sound: "default",
            badge: payload.badge ?? 1,
            "content-available": 1,
          },
        },
      },
      data: {
        ...payload.data,
        title: payload.title,
        body: payload.body,
      },
    };

    const response = await fetch("https://fcm.googleapis.com/fcm/send", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `key=${env.FIREBASE_SERVER_KEY}`,
      },
      body: JSON.stringify(message),
    });

    const result = await response.json();
    const error = fcmErrorFromResult(result);

    if (!response.ok || result.failure > 0) {
      console.error("FCM send failed:", result);
      return { ok: false, error };
    }

    return { ok: true };
  } catch (err) {
    console.error("FCM error:", err);
    return { ok: false };
  }
}

export async function sendPushNotification(
  payload: PushNotificationPayload,
): Promise<boolean> {
  return (await deliverPushNotification(payload)).ok;
}

/** High-priority push so the patient hears the ring when the phone is locked. */
export async function sendIncomingCallPush(
  token: string,
  data: IncomingCallPushData,
): Promise<boolean> {
  if (!env.FIREBASE_SERVER_KEY) {
    console.warn(
      "FCM: FIREBASE_SERVER_KEY not set — skipping incoming call push",
    );
    return false;
  }

  const title = "Incoming Call";
  const body = `${data.doctorName} is calling you`;

  try {
    const message = {
      to: token,
      priority: "high",
      notification: {
        title,
        body,
        sound: "default",
        android_channel_id: ANDROID_CALL_CHANNEL_ID,
      },
      android: {
        priority: "high",
        notification: {
          channel_id: ANDROID_CALL_CHANNEL_ID,
          sound: "default",
          default_sound: true,
          default_vibrate_timings: true,
          visibility: "public",
          notification_priority: "PRIORITY_MAX",
        },
      },
      apns: {
        headers: {
          "apns-priority": "10",
          "apns-push-type": "alert",
        },
        payload: {
          aps: {
            alert: { title, body },
            sound: "default",
            "content-available": 1,
            "interruption-level": "time-sensitive",
          },
        },
      },
      data: {
        type: "incoming_call",
        appointmentId: data.appointmentId,
        doctorName: data.doctorName,
        appointmentTime: data.appointmentTime,
        callerId: data.callerId,
        title,
        body,
      },
    };

    const response = await fetch("https://fcm.googleapis.com/fcm/send", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `key=${env.FIREBASE_SERVER_KEY}`,
      },
      body: JSON.stringify(message),
    });

    const result = await response.json();

    if (!response.ok || result.failure > 0) {
      console.error("FCM incoming call push failed:", result);
      return false;
    }

    return true;
  } catch (err) {
    console.error("FCM incoming call error:", err);
    return false;
  }
}

/** Data-only high-priority FCM so Android can show a native incoming-call UI. */
export function buildAndroidIncomingCallData(
  data: WebRtcIncomingCallPush,
): Record<string, string> {
  return {
    type: "incoming_call",
    callId: data.callId,
    callerId: data.callerId,
    callerName: data.callerName,
    callType: data.callType === "video" ? "video" : "audio",
    receiverId: data.receiverId,
    appointmentId: data.appointmentId,
    timeoutMs: String(RING_TIMEOUT_MS),
  };
}

async function sendAndroidDataPush(
  token: string,
  data: Record<string, string>,
): Promise<PushDeliveryResult> {
  if (!env.FIREBASE_SERVER_KEY) {
    console.warn("FCM: FIREBASE_SERVER_KEY not set — skipping Android call push");
    return { ok: false };
  }

  try {
    const message = {
      to: token,
      priority: "high",
      content_available: true,
      android: {
        priority: "high",
        ttl: "35s",
        direct_boot_ok: true,
      },
      data,
    };

    const response = await fetch("https://fcm.googleapis.com/fcm/send", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `key=${env.FIREBASE_SERVER_KEY}`,
      },
      body: JSON.stringify(message),
    });

    const result = await response.json();
    const error = fcmErrorFromResult(result);

    if (!response.ok || result.failure > 0) {
      console.error("FCM Android incoming call push failed:", result);
      return { ok: false, error };
    }

    return { ok: true };
  } catch (err) {
    console.error("FCM Android incoming call error:", err);
    return { ok: false };
  }
}

export async function sendAndroidIncomingCallPush(
  token: string,
  data: WebRtcIncomingCallPush,
): Promise<PushDeliveryResult> {
  return sendAndroidDataPush(token, buildAndroidIncomingCallData(data));
}

export async function sendAndroidIncomingCallEndedPush(
  token: string,
  data: { callId: string; status: string },
): Promise<PushDeliveryResult> {
  return sendAndroidDataPush(token, {
    type: "incoming_call_ended",
    callId: data.callId,
    status: data.status,
  });
}
