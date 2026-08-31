import prisma from "../config/prisma";

const socketsByUser = new Map<string, Set<string>>();

export type PresenceSnapshot = {
  userId: string;
  online: boolean;
  lastSeen: string | null;
};

export function presenceRoom(userId: string): string {
  return `presence:${userId}`;
}

export function resetPresenceForTests() {
  socketsByUser.clear();
}

export const presenceService = {
  presenceRoom,

  isOnline(userId: string): boolean {
    return (socketsByUser.get(userId)?.size ?? 0) > 0;
  },

  async snapshot(userId: string): Promise<PresenceSnapshot> {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { lastSeen: true },
    });
    return {
      userId,
      online: presenceService.isOnline(userId),
      lastSeen: user?.lastSeen?.toISOString() ?? null,
    };
  },

  async connect(
    userId: string,
    socketId: string,
  ): Promise<{ becameOnline: boolean; snapshot: PresenceSnapshot }> {
    let sockets = socketsByUser.get(userId);
    if (!sockets) {
      sockets = new Set();
      socketsByUser.set(userId, sockets);
    }
    const becameOnline = sockets.size === 0;
    sockets.add(socketId);
    return {
      becameOnline,
      snapshot: {
        userId,
        online: true,
        lastSeen: null,
      },
    };
  },

  async disconnect(
    userId: string,
    socketId: string,
  ): Promise<{ becameOffline: boolean; snapshot: PresenceSnapshot }> {
    const sockets = socketsByUser.get(userId);
    if (!sockets) {
      return {
        becameOffline: false,
        snapshot: await presenceService.snapshot(userId),
      };
    }
    sockets.delete(socketId);
    if (sockets.size > 0) {
      return {
        becameOffline: false,
        snapshot: {
          userId,
          online: true,
          lastSeen: null,
        },
      };
    }

    socketsByUser.delete(userId);
    const lastSeen = new Date();
    await prisma.user.update({
      where: { id: userId },
      data: { lastSeen },
    });
    return {
      becameOffline: true,
      snapshot: {
        userId,
        online: false,
        lastSeen: lastSeen.toISOString(),
      },
    };
  },
};
