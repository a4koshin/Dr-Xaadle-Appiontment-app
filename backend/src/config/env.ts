import dotenv from "dotenv";

dotenv.config();

function readOptional(name: string): string {
  return (process.env[name] || "").trim();
}

export const env = {
  DATABASE_URL: process.env.DATABASE_URL || "",
  DIRECT_URL: process.env.DIRECT_URL || "",
  PORT: process.env.PORT || 4000,
  JWT_SECRET: process.env.JWT_SECRET || "secret",
  JWT_REFRESH_SECRET: process.env.JWT_REFRESH_SECRET || "refresh_secret",

  EMAIL_USER: process.env.EMAIL_USER,
  EMAIL_PASS: process.env.EMAIL_PASS,

  AGORA_APP_ID: process.env.AGORA_APP_ID,
  AGORA_APP_CERT: process.env.AGORA_APP_CERT,

  STUN_URLS: process.env.STUN_URLS || "stun:stun.l.google.com:19302",
  TURN_URL: process.env.TURN_URL || "",
  TURN_USERNAME: process.env.TURN_USERNAME || "",
  TURN_CREDENTIAL: process.env.TURN_CREDENTIAL || "",
  FIREBASE_SERVER_KEY: process.env.FIREBASE_SERVER_KEY,

  APNS_KEY_ID: process.env.APNS_KEY_ID || "",
  APNS_TEAM_ID: process.env.APNS_TEAM_ID || "",
  APNS_BUNDLE_ID: process.env.APNS_BUNDLE_ID || "com.kooshin.drXaadle",
  APNS_KEY_P8: process.env.APNS_KEY_P8 || "",
  APNS_PRODUCTION: process.env.APNS_PRODUCTION === "true",

  CLOUDINARY_CLOUD_NAME: process.env.CLOUDINARY_CLOUD_NAME,
  CLOUDINARY_API_KEY: process.env.CLOUDINARY_API_KEY,
  CLOUDINARY_API_SECRET: process.env.CLOUDINARY_API_SECRET,

  GOOGLE_CLIENT_ID_IOS: process.env.GOOGLE_CLIENT_ID_IOS || "",
  GOOGLE_CLIENT_ID_ANDRIOD: process.env.GOOGLE_CLIENT_ID_ANDRIOD || "",
  GOOGLE_WEB_CLIENT_ID: process.env.GOOGLE_WEB_CLIENT_ID || "",
  GOOGLE_CLIENT_SECRET: process.env.GOOGLE_CLIENT_SECRET || "",

  TWILIO_ACCOUNT_SID: process.env.TWILIO_ACCOUNT_SID || "",
  TWILIO_AUTH_TOKEN: process.env.TWILIO_AUTH_TOKEN || "",
  TWILIO_PHONE_NUMBER: process.env.TWILIO_PHONE_NUMBER || "",

  NODE_ENV: process.env.NODE_ENV || "development",

  /**
   * WaafiPay Direct API (API_PURCHASE / API_REVERSAL).
   * Names follow official docs: merchantUid, apiUserId, apiKey.
   * No Waafi keys existed in this repo's .env at integration time.
   */
  WAAFI_MERCHANT_UID: readOptional("WAAFI_MERCHANT_UID"),
  WAAFI_API_USER_ID: readOptional("WAAFI_API_USER_ID"),
  WAAFI_API_KEY: readOptional("WAAFI_API_KEY"),
  /** Production default: https://api.waafipay.net/asm — sandbox: https://sandbox.waafipay.com/asm */
  WAAFI_API_URL:
    readOptional("WAAFI_API_URL") || "https://api.waafipay.net/asm",
  WAAFI_CURRENCY: readOptional("WAAFI_CURRENCY") || "USD",
  /** HPP credentials — required for HPP_GETTRANINFO reconciliation (official inquiry API). */
  WAAFI_STORE_ID: readOptional("WAAFI_STORE_ID"),
  WAAFI_HPP_KEY: readOptional("WAAFI_HPP_KEY"),
  /** HMAC secret returned by WEBHOOK_REGISTER (`params.secret`). */
  WAAFI_WEBHOOK_SECRET: readOptional("WAAFI_WEBHOOK_SECRET"),
  /**
   * Non-production only. When true AND direct API credentials are missing,
   * schedule a local SUCCESS after a short delay (never in production).
   */
  WAAFI_ALLOW_DEV_SIMULATION:
    process.env.WAAFI_ALLOW_DEV_SIMULATION === "true",
};

export function isWaafiDirectApiConfigured(): boolean {
  return Boolean(
    env.WAAFI_MERCHANT_UID && env.WAAFI_API_USER_ID && env.WAAFI_API_KEY,
  );
}

export function isWaafiHppInquiryConfigured(): boolean {
  return Boolean(
    env.WAAFI_MERCHANT_UID && env.WAAFI_STORE_ID && env.WAAFI_HPP_KEY,
  );
}

export function isWaafiWebhookConfigured(): boolean {
  return Boolean(env.WAAFI_WEBHOOK_SECRET && env.WAAFI_MERCHANT_UID);
}

export function allowDevPaymentSimulation(): boolean {
  return (
    env.NODE_ENV !== "production" &&
    env.WAAFI_ALLOW_DEV_SIMULATION &&
    !isWaafiDirectApiConfigured()
  );
}

export function assertProductionSecrets() {
  const nodeEnv = process.env.NODE_ENV || env.NODE_ENV;
  if (nodeEnv !== "production") {
    return;
  }
  if (!process.env.JWT_SECRET || env.JWT_SECRET === "secret") {
    throw new Error("JWT_SECRET must be set to a strong value in production.");
  }
  if (
    !process.env.JWT_REFRESH_SECRET ||
    env.JWT_REFRESH_SECRET === "refresh_secret"
  ) {
    throw new Error(
      "JWT_REFRESH_SECRET must be set to a strong value in production.",
    );
  }
  if (!isWaafiDirectApiConfigured()) {
    throw new Error(
      "WAAFI_MERCHANT_UID, WAAFI_API_USER_ID, and WAAFI_API_KEY must be set in production.",
    );
  }
  if (!isWaafiWebhookConfigured()) {
    throw new Error(
      "WAAFI_WEBHOOK_SECRET and WAAFI_MERCHANT_UID must be set in production for webhook verification.",
    );
  }
}
