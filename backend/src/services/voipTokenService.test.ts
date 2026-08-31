import { beforeEach, describe, expect, it, vi } from "vitest";

vi.mock("../config/prisma", () => ({
  default: {
    voipDeviceToken: {
      findUnique: vi.fn(),
      create: vi.fn(),
      update: vi.fn(),
      deleteMany: vi.fn(),
      findMany: vi.fn(),
    },
  },
}));

import prisma from "../config/prisma";
import { voipTokenService } from "./voipTokenService";

describe("voipTokenService", () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it("stores a PushKit token separately from FCM", async () => {
    vi.mocked(prisma.voipDeviceToken.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.voipDeviceToken.create).mockResolvedValue({
      id: "voip-1",
      token: "voip-token",
      deviceId: "iphone-1",
    } as never);

    const saved = await voipTokenService.register("user-1", {
      token: "voip-token",
      deviceId: "iphone-1",
    });

    expect(saved.token).toBe("voip-token");
    expect(prisma.voipDeviceToken.create).toHaveBeenCalledWith({
      data: { userId: "user-1", token: "voip-token", deviceId: "iphone-1" },
    });
  });
});
