import crypto from "crypto";
import { randomUUID } from "crypto";
import {
  env,
  isWaafiDirectApiConfigured,
  isWaafiHppInquiryConfigured,
} from "../config/env";
import { normalizePhone } from "./phone";

const DEFAULT_TIMEOUT_MS = 120_000;

export type WaafiPurchaseInput = {
  referenceId: string;
  accountNo: string;
  amount: number;
  currency?: string;
  description?: string;
};

export type WaafiPurchaseResult =
  | {
      outcome: "APPROVED" | "DECLINED" | "FAILED" | "PENDING";
      requestId: string;
      responseCode: string;
      responseMsg: string;
      transactionId?: string;
      issuerTransactionId?: string;
      referenceId?: string;
      state?: string;
      txAmount?: number;
      rawSafe: Record<string, unknown>;
    }
  | {
      outcome: "NETWORK_ERROR" | "TIMEOUT" | "NOT_CONFIGURED" | "INVALID_INPUT";
      requestId?: string;
      message: string;
    };

export type WaafiInquiryResult =
  | {
      ok: true;
      status: string;
      transactionId?: string;
      referenceId?: string;
      amount?: number;
      currency?: string;
      rawSafe: Record<string, unknown>;
    }
  | { ok: false; message: string };

export type WaafiReversalResult =
  | {
      ok: true;
      state: string;
      transactionId?: string;
      referenceId?: string;
    }
  | { ok: false; message: string };

type AsmResponse = {
  schemaVersion?: string;
  timestamp?: string;
  responseId?: string;
  responseCode?: string;
  errorCode?: string;
  responseMsg?: string;
  params?: Record<string, unknown>;
};

function waafiTimestamp(): string {
  // Docs use a datetime-like timestamp string; ISO without timezone Z is fine.
  return new Date().toISOString().replace("T", " ").replace("Z", "");
}

function formatAmount(amount: number): string {
  return amount.toFixed(2);
}

function normalizeState(value: unknown): string {
  return String(value ?? "")
    .trim()
    .toUpperCase();
}

function mapPurchaseOutcome(state: string): "APPROVED" | "DECLINED" | "FAILED" | "PENDING" {
  if (state === "APPROVED") return "APPROVED";
  if (state === "DECLINED" || state === "CANCELLED" || state === "CANCELED") {
    return "DECLINED";
  }
  if (state === "FAILED") return "FAILED";
  return "PENDING";
}

function safeParams(params: Record<string, unknown> | undefined): Record<string, unknown> {
  if (!params) return {};
  const {
    accountNo: _accountNo,
    ...rest
  } = params;
  return rest;
}

async function postAsm(
  serviceName: string,
  serviceParams: Record<string, unknown>,
  timeoutMs = DEFAULT_TIMEOUT_MS,
): Promise<{ requestId: string; httpStatus: number; body: AsmResponse }> {
  const requestId = randomUUID();
  const payload = {
    schemaVersion: "1.0",
    requestId,
    timestamp: waafiTimestamp(),
    channelName: "WEB",
    serviceName,
    serviceParams,
  };

  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);

  try {
    const res = await fetch(env.WAAFI_API_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
      signal: controller.signal,
    });

    let body: AsmResponse = {};
    try {
      body = (await res.json()) as AsmResponse;
    } catch {
      body = {};
    }

    return { requestId, httpStatus: res.status, body };
  } finally {
    clearTimeout(timer);
  }
}

/**
 * Direct API purchase (EVC Plus / MWALLET_ACCOUNT).
 * Official serviceName: API_PURCHASE → https://docs.waafipay.com/purchase-api
 *
 * responseCode 2001 means the request was processed — check params.state for
 * transaction outcome (APPROVED / DECLINED / …).
 */
export async function waafiPurchase(
  input: WaafiPurchaseInput,
): Promise<WaafiPurchaseResult> {
  if (!isWaafiDirectApiConfigured()) {
    return { outcome: "NOT_CONFIGURED", message: "Waafi direct API is not configured." };
  }

  const accountNo = normalizePhone(input.accountNo);
  if (!accountNo || accountNo.length < 10) {
    return { outcome: "INVALID_INPUT", message: "Invalid payer account number." };
  }

  const referenceId = input.referenceId.trim();
  if (!/^[A-Za-z0-9._-]{1,50}$/.test(referenceId)) {
    return {
      outcome: "INVALID_INPUT",
      message: "referenceId must be 1-50 chars: letters, numbers, dashes, underscores, dots.",
    };
  }

  const currency = (input.currency || env.WAAFI_CURRENCY || "USD").toUpperCase();
  const amount = formatAmount(input.amount);

  try {
    const { requestId, httpStatus, body } = await postAsm("API_PURCHASE", {
      merchantUid: env.WAAFI_MERCHANT_UID,
      apiUserId: env.WAAFI_API_USER_ID,
      apiKey: env.WAAFI_API_KEY,
      paymentMethod: "MWALLET_ACCOUNT",
      payerInfo: { accountNo },
      transactionInfo: {
        referenceId,
        invoiceId: referenceId,
        amount,
        currency,
        description: input.description || `Consultation ${referenceId}`,
      },
    });

    const params = body.params || {};
    const state = normalizeState(params.state);
    const responseCode = String(body.responseCode || "");
    const responseMsg = String(body.responseMsg || "");
    const txAmountRaw = params.txAmount ?? params.amount;
    const txAmount =
      txAmountRaw != null && txAmountRaw !== ""
        ? Number(txAmountRaw)
        : undefined;

    // HTTP / transport failure without parseable outcome → uncertain / pending
    if (httpStatus >= 500) {
      return {
        outcome: "PENDING",
        requestId,
        responseCode,
        responseMsg: responseMsg || `HTTP ${httpStatus}`,
        transactionId: params.transactionId != null ? String(params.transactionId) : undefined,
        issuerTransactionId:
          params.issuerTransactionId != null
            ? String(params.issuerTransactionId)
            : undefined,
        referenceId:
          params.referenceId != null ? String(params.referenceId) : referenceId,
        state: state || undefined,
        txAmount: Number.isFinite(txAmount) ? txAmount : undefined,
        rawSafe: {
          responseCode,
          responseMsg,
          errorCode: body.errorCode,
          ...safeParams(params),
        },
      };
    }

    // Credential / hard API errors (e.g. 5301) — no charge created
    if (responseCode && responseCode !== "2001" && !state) {
      return {
        outcome: "FAILED",
        requestId,
        responseCode,
        responseMsg: responseMsg || "Waafi purchase rejected",
        rawSafe: {
          responseCode,
          responseMsg,
          errorCode: body.errorCode,
        },
      };
    }

    const outcome =
      responseCode === "2001" && state
        ? mapPurchaseOutcome(state)
        : state
          ? mapPurchaseOutcome(state)
          : responseCode === "2001"
            ? "PENDING"
            : "FAILED";

    return {
      outcome,
      requestId,
      responseCode,
      responseMsg,
      transactionId:
        params.transactionId != null ? String(params.transactionId) : undefined,
      issuerTransactionId:
        params.issuerTransactionId != null
          ? String(params.issuerTransactionId)
          : undefined,
      referenceId:
        params.referenceId != null ? String(params.referenceId) : referenceId,
      state: state || undefined,
      txAmount: Number.isFinite(txAmount) ? txAmount : undefined,
      rawSafe: {
        responseCode,
        responseMsg,
        errorCode: body.errorCode,
        ...safeParams(params),
      },
    };
  } catch (err: unknown) {
    const name = err instanceof Error ? err.name : "";
    const message = err instanceof Error ? err.message : "Waafi request failed";
    if (name === "AbortError") {
      return {
        outcome: "TIMEOUT",
        message: "Waafi purchase timed out; payment may still be processing.",
      };
    }
    return { outcome: "NETWORK_ERROR", message };
  }
}

/**
 * Official transaction inquiry uses HPP_GETTRANINFO (HPP credentials).
 * https://docs.waafipay.com/hpp-api
 */
export async function waafiGetTranInfo(input: {
  referenceId?: string;
  transactionId?: string;
}): Promise<WaafiInquiryResult> {
  if (!isWaafiHppInquiryConfigured()) {
    return { ok: false, message: "Waafi HPP inquiry credentials are not configured." };
  }
  if (!input.referenceId && !input.transactionId) {
    return { ok: false, message: "referenceId or transactionId is required." };
  }

  try {
    const serviceParams: Record<string, unknown> = {
      merchantUid: env.WAAFI_MERCHANT_UID,
      storeId: env.WAAFI_STORE_ID,
      hppKey: env.WAAFI_HPP_KEY,
    };
    if (input.referenceId) serviceParams.referenceId = input.referenceId;
    if (input.transactionId) serviceParams.transactionId = input.transactionId;

    const { body } = await postAsm("HPP_GETTRANINFO", serviceParams, 30_000);
    const params = body.params || {};
    if (String(body.responseCode) !== "2001") {
      return {
        ok: false,
        message: String(body.responseMsg || "Inquiry failed"),
      };
    }

    const status = normalizeState(params.status || params.tranStatusDesc);
    const amountRaw = params.tranAmount ?? params.amount;
    return {
      ok: true,
      status,
      transactionId:
        params.transactionId != null ? String(params.transactionId) : undefined,
      referenceId:
        params.referenceId != null ? String(params.referenceId) : input.referenceId,
      amount: amountRaw != null ? Number(amountRaw) : undefined,
      currency: params.currency != null ? String(params.currency) : undefined,
      rawSafe: {
        responseCode: body.responseCode,
        responseMsg: body.responseMsg,
        ...safeParams(params),
      },
    };
  } catch (err: unknown) {
    return {
      ok: false,
      message: err instanceof Error ? err.message : "Inquiry request failed",
    };
  }
}

/**
 * Purchase reversal within 24h (unsettleed). Official: API_REVERSAL.
 */
export async function waafiReversal(input: {
  transactionId: string;
  description?: string;
}): Promise<WaafiReversalResult> {
  if (!isWaafiDirectApiConfigured()) {
    return { ok: false, message: "Waafi direct API is not configured." };
  }

  try {
    const { body } = await postAsm("API_REVERSAL", {
      merchantUid: env.WAAFI_MERCHANT_UID,
      apiUserId: env.WAAFI_API_USER_ID,
      apiKey: env.WAAFI_API_KEY,
      transactionId: input.transactionId,
      description: input.description || "Refund",
    });

    const params = body.params || {};
    const state = normalizeState(params.state);
    if (String(body.responseCode) !== "2001" || state !== "APPROVED") {
      return {
        ok: false,
        message: String(body.responseMsg || "Reversal failed"),
      };
    }

    return {
      ok: true,
      state,
      transactionId:
        params.transactionId != null ? String(params.transactionId) : undefined,
      referenceId:
        params.referenceId != null ? String(params.referenceId) : undefined,
    };
  } catch (err: unknown) {
    return {
      ok: false,
      message: err instanceof Error ? err.message : "Reversal request failed",
    };
  }
}

/**
 * Verify Waafi webhook HMAC-SHA256.
 * Signing string: `{timestamp}.{event_id}.{raw_body_bytes}`
 * https://docs.waafipay.com/webhooks
 */
export function verifyWaafiWebhookSignature(input: {
  timestamp: string;
  eventId: string;
  signature: string;
  rawBody: Buffer | string;
  secret: string;
  maxSkewSeconds?: number;
}): { ok: true } | { ok: false; reason: string } {
  const { timestamp, eventId, signature, rawBody, secret } = input;
  const maxSkew = input.maxSkewSeconds ?? 300;

  if (!timestamp || !eventId || !signature || !secret) {
    return { ok: false, reason: "Missing webhook signature headers or secret." };
  }

  const ts = Number(timestamp);
  if (!Number.isFinite(ts)) {
    return { ok: false, reason: "Invalid webhook timestamp." };
  }
  const now = Math.floor(Date.now() / 1000);
  if (Math.abs(now - ts) > maxSkew) {
    return { ok: false, reason: "Webhook timestamp outside allowed window." };
  }

  const body =
    typeof rawBody === "string" ? rawBody : rawBody.toString("utf8");
  const signingString = `${timestamp}.${eventId}.${body}`;
  const expected = crypto
    .createHmac("sha256", secret)
    .update(signingString, "utf8")
    .digest("hex");

  const sigBuf = Buffer.from(signature.toLowerCase(), "utf8");
  const expBuf = Buffer.from(expected.toLowerCase(), "utf8");
  if (sigBuf.length !== expBuf.length) {
    return { ok: false, reason: "Invalid webhook signature." };
  }
  if (!crypto.timingSafeEqual(sigBuf, expBuf)) {
    return { ok: false, reason: "Invalid webhook signature." };
  }

  return { ok: true };
}

export function inquiryLooksApproved(status: string): boolean {
  return normalizeState(status) === "APPROVED";
}

export function inquiryLooksFailed(status: string): boolean {
  const s = normalizeState(status);
  return (
    s === "DECLINED" ||
    s === "FAILED" ||
    s === "CANCELLED" ||
    s === "CANCELED"
  );
}
