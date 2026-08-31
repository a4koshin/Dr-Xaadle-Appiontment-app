import { verifyToken } from "./jwt";
import prisma from "../config/prisma";
import type { Socket } from "socket.io";

export function tokenFromHandshake(socket: Socket): unknown {
  const auth = socket.handshake.auth as { token?: unknown } | undefined;
  if (auth?.token) {
    return auth.token;
  }
  const header = socket.handshake.headers.authorization;
  if (typeof header === "string" && header.startsWith("Bearer ")) {
    return header.slice("Bearer ".length);
  }
  return undefined;
}

export async function authenticateSocketToken(token: unknown): Promise<{
  id: string;
  role: string;
}> {
  if (typeof token !== "string" || token.trim().length === 0) {
    throw new Error("Unauthorized. Token is missing.");
  }

  const blacklisted = await prisma.tokenBlacklist.findFirst({
    where: { token },
  });
  if (blacklisted) {
    throw new Error("Token has been revoked. Please log in again.");
  }

  const decoded = verifyToken(token) as { id?: string };
  if (!decoded.id) {
    throw new Error("Invalid or expired token.");
  }

  const user = await prisma.user.findUnique({
    where: { id: decoded.id },
    select: { id: true, role: true, deletedAt: true },
  });

  if (!user || user.deletedAt) {
    throw new Error("Account has been deleted. Please log in again.");
  }

  return { id: user.id, role: user.role };
}
