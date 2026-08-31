import { beforeEach, describe, expect, it, vi } from "vitest";

vi.mock("../config/prisma", () => ({
  default: {
    user: {
      findUnique: vi.fn(),
      update: vi.fn(),
    },
  },
}));

import prisma from "../config/prisma";
import {
  presenceService,
  resetPresenceForTests,
} from "./presenceService";

describe("presenceService", () => {
  beforeEach(() => {
    resetPresenceForTests();
    vi.clearAllMocks();
    vi.mocked(prisma.user.findUnique).mockResolvedValue({
      lastSeen: new Date("2026-08-31T08:00:00.000Z"),
    } as never);
    vi.mocked(prisma.user.update).mockResolvedValue({} as never);
  });

  it("marks a user online on connect and offline on last disconnect", async () => {
    const first = await presenceService.connect("doctor-1", "socket-a");
    expect(first.becameOnline).toBe(true);
    expect(presenceService.isOnline("doctor-1")).toBe(true);

    const stillOnline = await presenceService.disconnect(
      "doctor-1",
      "socket-b",
    );
    expect(stillOnline.becameOffline).toBe(false);
    expect(presenceService.isOnline("doctor-1")).toBe(true);

    const offline = await presenceService.disconnect("doctor-1", "socket-a");
    expect(offline.becameOffline).toBe(true);
    expect(offline.snapshot.online).toBe(false);
    expect(offline.snapshot.lastSeen).toBeTruthy();
    expect(presenceService.isOnline("doctor-1")).toBe(false);
    expect(prisma.user.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: "doctor-1" },
        data: expect.objectContaining({ lastSeen: expect.any(Date) }),
      }),
    );
  });

  it("stays online while a second device is connected", async () => {
    await presenceService.connect("patient-1", "phone");
    await presenceService.connect("patient-1", "tablet");

    const firstLeave = await presenceService.disconnect(
      "patient-1",
      "phone",
    );
    expect(firstLeave.becameOffline).toBe(false);
    expect(presenceService.isOnline("patient-1")).toBe(true);
  });

  it("returns lastSeen from the database in a snapshot", async () => {
    const snapshot = await presenceService.snapshot("patient-1");
    expect(snapshot).toEqual({
      userId: "patient-1",
      online: false,
      lastSeen: "2026-08-31T08:00:00.000Z",
    });
  });

  it("comes back online after reconnect without polling", async () => {
    await presenceService.connect("patient-1", "socket-a");
    await presenceService.disconnect("patient-1", "socket-a");
    expect(presenceService.isOnline("patient-1")).toBe(false);

    const again = await presenceService.connect("patient-1", "socket-b");
    expect(again.becameOnline).toBe(true);
    expect(presenceService.isOnline("patient-1")).toBe(true);
  });
});
