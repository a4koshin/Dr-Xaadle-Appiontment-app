import fs from "node:fs";
import http2 from "node:http2";
import jwt from "jsonwebtoken";
import { env } from "../config/env";
import { RING_TIMEOUT_MS, type PushDeliveryResult, type WebRtcIncomingCallPush } from "./fcm";

const INVALID_APNS_REASONS = new Set([
  "BadDeviceToken",
  "Unregistered",
  "ExpiredProviderToken",
  "InvalidProviderToken",
]);

export function buildVoipIncomingCallPayload(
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

export function isInvalidApnsReason(reason: string | undefined): boolean {
  return Boolean(reason && INVALID_APNS_REASONS.has(reason));
}

function looksLikeKeyPath(value: string): boolean {
  return (
    value.endsWith(".p8") ||
    value.startsWith("/") ||
    value.startsWith("./") ||
    value.startsWith("../")
  );
}

/** Resolve APNS_KEY_P8 to PEM text. Never logs key material. */
export function resolveApnsPrivateKey(raw: string): string | null {
  const trimmed = raw.trim().replace(/^["']|["']$/g, "");
  if (!trimmed) {
    return null;
  }
  if (looksLikeKeyPath(trimmed)) {
    try {
      return fs.readFileSync(trimmed, "utf8").trim();
    } catch {
      console.warn("APNs: APNS_KEY_P8 path could not be read");
      return null;
    }
  }
  const pem = trimmed.replace(/\\n/g, "\n");
  if (!pem.includes("BEGIN PRIVATE KEY") || !pem.includes("END PRIVATE KEY")) {
    console.warn(
      "APNs: APNS_KEY_P8 must be a complete PEM (BEGIN/END PRIVATE KEY) or a .p8 file path",
    );
    return null;
  }
  return pem;
}

function apnsHost(): string {
  return env.APNS_PRODUCTION
    ? "https://api.push.apple.com"
    : "https://api.sandbox.push.apple.com";
}

function createProviderToken(): string | null {
  if (!env.APNS_KEY_P8 || !env.APNS_KEY_ID || !env.APNS_TEAM_ID) {
    return null;
  }
  const key = resolveApnsPrivateKey(env.APNS_KEY_P8);
  if (!key) {
    return null;
  }
  try {
    return jwt.sign({}, key, {
      algorithm: "ES256",
      keyid: env.APNS_KEY_ID,
      issuer: env.APNS_TEAM_ID,
      expiresIn: "50m",
    });
  } catch {
    console.warn("APNs: APNS_KEY_P8 is not a valid ES256 private key");
    return null;
  }
}

export async function sendVoipPush(
  deviceToken: string,
  data: WebRtcIncomingCallPush,
): Promise<PushDeliveryResult> {
  const providerToken = createProviderToken();
  if (!providerToken) {
    console.warn("APNs: VoIP key is not configured — skipping iOS incoming call push");
    return { ok: false };
  }

  const payload = buildVoipIncomingCallPayload(data);
  const body = JSON.stringify({
    aps: {},
    ...payload,
  });
  const serialized = JSON.stringify(payload);
  if (/diagnos|prescription|medical history/i.test(serialized)) {
    return { ok: false, error: "Refusing to send medical content in a VoIP payload." };
  }

  return new Promise((resolve) => {
    const client = http2.connect(apnsHost());
    client.on("error", (error) => {
      console.error("APNs VoIP connection error:", error);
      client.close();
      resolve({ ok: false });
    });

    const request = client.request({
      ":method": "POST",
      ":path": `/3/device/${deviceToken}`,
      authorization: `bearer ${providerToken}`,
      "apns-topic": `${env.APNS_BUNDLE_ID}.voip`,
      "apns-push-type": "voip",
      "apns-priority": "10",
      "apns-expiration": String(Math.floor(Date.now() / 1000) + 35),
      "content-type": "application/json",
    });

    let status = 0;
    let responseBody = "";
    request.on("response", (headers) => {
      status = Number(headers[":status"] ?? 0);
    });
    request.setEncoding("utf8");
    request.on("data", (chunk) => {
      responseBody += chunk;
    });
    request.on("end", () => {
      client.close();
      if (status === 200) {
        resolve({ ok: true });
        return;
      }
      let reason: string | undefined;
      try {
        reason = JSON.parse(responseBody).reason as string | undefined;
      } catch {
        reason = responseBody || `HTTP ${status}`;
      }
      console.error("APNs VoIP push failed:", { status, reason });
      resolve({ ok: false, error: reason });
    });
    request.end(body);
  });
}
