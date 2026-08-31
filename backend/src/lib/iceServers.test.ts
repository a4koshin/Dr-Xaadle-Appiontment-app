import { describe, expect, it, vi } from "vitest";
import { getIceServers } from "./iceServers";

describe("getIceServers", () => {
  it("always includes STUN and omits TURN when credentials are missing", async () => {
    vi.resetModules();
    vi.doMock("../config/env", () => ({
      env: {
        STUN_URLS: "stun:stun.l.google.com:19302",
        TURN_URL: "turn:turn.example.com:3478",
        TURN_USERNAME: "",
        TURN_CREDENTIAL: "",
      },
    }));
    const { getIceServers: load } = await import("./iceServers");
    const servers = load();
    expect(servers.some((server) => String(server.urls).includes("stun:"))).toBe(
      true,
    );
    expect(servers.some((server) => server.username)).toBe(false);
  });

  it("includes TURN from environment configuration", async () => {
    vi.resetModules();
    vi.doMock("../config/env", () => ({
      env: {
        STUN_URLS: "stun:stun.l.google.com:19302",
        TURN_URL: "turn:turn.example.com:3478",
        TURN_USERNAME: "turn-user",
        TURN_CREDENTIAL: "secret",
      },
    }));
    const { getIceServers: load } = await import("./iceServers");
    const servers = load();
    expect(servers).toContainEqual({
      urls: "turn:turn.example.com:3478",
      username: "turn-user",
      credential: "secret",
    });
  });
});

describe("getIceServers default", () => {
  it("returns at least one STUN server", () => {
    expect(getIceServers().length).toBeGreaterThan(0);
  });
});
