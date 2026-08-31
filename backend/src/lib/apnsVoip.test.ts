import { generateKeyPairSync } from "node:crypto";
import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, expect, it } from "vitest";
import {
  buildVoipIncomingCallPayload,
  resolveApnsPrivateKey,
} from "./apnsVoip";

function sampleEcPem() {
  const { privateKey } = generateKeyPairSync("ec", { namedCurve: "P-256" });
  return privateKey.export({ type: "pkcs8", format: "pem" }).toString();
}

describe("iOS VoIP incoming call payload", () => {
  it("uses only display-safe call identifiers", () => {
    const data = buildVoipIncomingCallPayload({
      callId: "call_123",
      callerId: "user_123",
      callerName: "Dr Xaadle",
      callType: "video",
      receiverId: "patient-1",
      appointmentId: "appt-1",
    });

    expect(data).toEqual({
      type: "incoming_call",
      callId: "call_123",
      callerId: "user_123",
      callerName: "Dr Xaadle",
      callType: "video",
      receiverId: "patient-1",
      appointmentId: "appt-1",
      timeoutMs: "30000",
    });
    expect(JSON.stringify(data).toLowerCase()).not.toContain("diagnos");
    expect(JSON.stringify(data).toLowerCase()).not.toContain("prescription");
    expect(JSON.stringify(data).toLowerCase()).not.toContain("medical history");
  });
});

describe("resolveApnsPrivateKey", () => {
  it("accepts PEM with escaped newlines", () => {
    const pem = sampleEcPem();
    const escaped = pem.replace(/\n/g, "\\n");
    const resolved = resolveApnsPrivateKey(escaped);
    expect(resolved).toContain("BEGIN PRIVATE KEY");
    expect(resolved).toContain("END PRIVATE KEY");
    expect(resolved?.includes("\\n")).toBe(false);
  });

  it("rejects a truncated BEGIN-only value", () => {
    expect(resolveApnsPrivateKey("-----BEGIN PRIVATE KEY-----")).toBeNull();
  });

  it("reads a .p8 path without treating it as PEM text", () => {
    const pem = sampleEcPem();
    const dir = mkdtempSync(join(tmpdir(), "apns-"));
    const path = join(dir, "AuthKey_TEST.p8");
    writeFileSync(path, pem);
    const resolved = resolveApnsPrivateKey(path);
    expect(resolved).toContain("BEGIN PRIVATE KEY");
    expect(resolved).toContain("END PRIVATE KEY");
  });
});

describe("iOS VoIP incoming call payload", () => {
  it("uses only display-safe call identifiers", () => {
    const data = buildVoipIncomingCallPayload({
      callId: "call_123",
      callerId: "user_123",
      callerName: "Dr Xaadle",
      callType: "video",
      receiverId: "patient-1",
      appointmentId: "appt-1",
    });

    expect(data).toEqual({
      type: "incoming_call",
      callId: "call_123",
      callerId: "user_123",
      callerName: "Dr Xaadle",
      callType: "video",
      receiverId: "patient-1",
      appointmentId: "appt-1",
      timeoutMs: "30000",
    });
    expect(JSON.stringify(data).toLowerCase()).not.toContain("diagnos");
    expect(JSON.stringify(data).toLowerCase()).not.toContain("prescription");
    expect(JSON.stringify(data).toLowerCase()).not.toContain("medical history");
  });
});
