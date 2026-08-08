import { Request, Response, NextFunction } from "express";
import { verifyToken } from "../lib/jwt";
import prisma from "../config/prisma";

export const authMiddleware = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const authHeader = req.headers.authorization;

    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      return res.status(401).json({
        success: false,
        message: "Unauthorized. Token is missing.",
      });
    }

    const token = authHeader.split(" ")[1];

    const blacklisted = await prisma.tokenBlacklist.findFirst({
      where: { token },
    });
    if (blacklisted) {
      return res.status(401).json({
        success: false,
        message: "Token has been revoked. Please log in again.",
      });
    }

    const decoded = verifyToken(token) as {
      id?: string;
      role?: "ADMIN" | "DOCTOR" | "PATIENT";
    };

    if (!decoded.id) {
      return res.status(401).json({
        success: false,
        message: "Invalid or expired token.",
      });
    }

    const user = await prisma.user.findUnique({
      where: { id: decoded.id },
      select: { id: true, role: true, deletedAt: true },
    });

    if (!user || user.deletedAt) {
      return res.status(401).json({
        success: false,
        message: "Account has been deleted. Please log in again.",
      });
    }

    // Always authorize from the database role. JWT role can be stale
    // after a DB reset or if the token was issued before a role change.
    req.user = {
      id: user.id,
      role: user.role,
    };
    (req as Request & { token?: string }).token = token;

    next();
  } catch {
    return res.status(401).json({
      success: false,
      message: "Invalid or expired token.",
    });
  }
};
