import { describe, expect, it } from "vitest";
import { authenticateSocketToken, tokenFromHandshake } from "./socketAuth";

describe("authenticateSocketToken", () => {
  it("rejects a missing token without trusting client user ids", async () => {
    await expect(authenticateSocketToken(undefined)).rejects.toThrow(
      "Unauthorized. Token is missing.",
    );
    await expect(authenticateSocketToken("")).rejects.toThrow(
      "Unauthorized. Token is missing.",
    );
  });
});

describe("tokenFromHandshake", () => {
  it("reads the handshake auth token before the Authorization header", () => {
    const socket = {
      handshake: {
        auth: { token: "auth-token" },
        headers: { authorization: "Bearer header-token" },
      },
    };
    expect(tokenFromHandshake(socket as never)).toBe("auth-token");
  });

  it("falls back to a Bearer header", () => {
    const socket = {
      handshake: {
        auth: {},
        headers: { authorization: "Bearer header-token" },
      },
    };
    expect(tokenFromHandshake(socket as never)).toBe("header-token");
  });
});

describe("authenticateSocketToken", () => {
  it("rejects a missing token without trusting client user ids", async () => {
    await expect(authenticateSocketToken(undefined)).rejects.toThrow(
      "Unauthorized. Token is missing.",
    );
    await expect(authenticateSocketToken("")).rejects.toThrow(
      "Unauthorized. Token is missing.",
    );
  });
});
