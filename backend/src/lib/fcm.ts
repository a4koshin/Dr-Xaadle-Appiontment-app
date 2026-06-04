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
  PRESCRIPTION_READY: "Prescription Ready 💊",
  CALL_REMINDER: "Your Call is Starting Soon 📞",
  PAYMENT_CONFIRMED: "Payment Confirmed 🎉",
  PAYMENT_REFUNDED: "Payment Refunded 💸",
  REMINDER_1H: "Appointment in 1 Hour ⏰",
  REMINDER_15M: "Appointment Starting Soon 🔔",
} as const;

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
      notification: {
        title: payload.title,
        body: payload.body,
      },
      data: payload.data ?? {},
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
