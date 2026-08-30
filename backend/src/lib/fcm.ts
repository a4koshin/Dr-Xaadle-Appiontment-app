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

const ANDROID_CHANNEL_ID = "dr_xaadle_alerts";
const ANDROID_CALL_CHANNEL_ID = "dr_xaadle_incoming_calls";

export interface IncomingCallPushData {
  appointmentId: string;
  doctorName: string;
  appointmentTime: string;
  callerId: string;
}

export async function sendPushNotification(
  payload: PushNotificationPayload,
): Promise<boolean> {
  if (!env.FIREBASE_SERVER_KEY) {
    console.warn(
      "FCM: FIREBASE_SERVER_KEY not set — skipping push notification",
    );
    return false;
  }

  try {
    const message = {
      to: payload.token,
      priority: "high",
      notification: {
        title: payload.title,
        body: payload.body,
        sound: "default",
        android_channel_id: ANDROID_CHANNEL_ID,
      },
      android: {
        priority: "high",
        notification: {
          channel_id: ANDROID_CHANNEL_ID,
          sound: "default",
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
            badge: 1,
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

    if (!response.ok || result.failure > 0) {
      console.error("FCM send failed:", result);
      return false;
    }

    return true;
  } catch (err) {
    console.error("FCM error:", err);
    return false;
  }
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
