import prisma from "../config/prisma";

export const voipTokenService = {
  register: async (
    userId: string,
    input: { token: string; deviceId?: string },
  ) => {
    const token = input.token.trim();
    if (!token) {
      throw new Error("VoIP token is required.");
    }
    const deviceId = input.deviceId?.trim() || token.slice(-24);

    const existingByToken = await prisma.voipDeviceToken.findUnique({
      where: { token },
    });
    if (existingByToken) {
      return prisma.voipDeviceToken.update({
        where: { id: existingByToken.id },
        data: { userId, deviceId, lastUsedAt: new Date() },
      });
    }

    const existingByDevice = await prisma.voipDeviceToken.findUnique({
      where: { userId_deviceId: { userId, deviceId } },
    });
    if (existingByDevice) {
      return prisma.voipDeviceToken.update({
        where: { id: existingByDevice.id },
        data: { token, lastUsedAt: new Date() },
      });
    }

    return prisma.voipDeviceToken.create({
      data: { userId, token, deviceId },
    });
  },

  unregister: async (
    userId: string,
    input: { token?: string; deviceId?: string } = {},
  ) => {
    const token = input.token?.trim();
    const deviceId = input.deviceId?.trim();
    if (token) {
      await prisma.voipDeviceToken.deleteMany({ where: { userId, token } });
      return;
    }
    if (deviceId) {
      await prisma.voipDeviceToken.deleteMany({ where: { userId, deviceId } });
    }
  },

  unregisterAll: async (userId: string) => {
    await prisma.voipDeviceToken.deleteMany({ where: { userId } });
  },

  removeInvalidToken: async (token: string) => {
    const trimmed = token.trim();
    if (!trimmed) {
      return;
    }
    await prisma.voipDeviceToken.deleteMany({ where: { token: trimmed } });
  },

  listTokens: async (userId: string) => {
    const rows = await prisma.voipDeviceToken.findMany({
      where: { userId },
      select: { token: true },
    });
    return [...new Set(rows.map((row) => row.token))];
  },
};
