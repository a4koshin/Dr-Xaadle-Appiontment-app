import jwt from "jsonwebtoken";
import crypto from "crypto";
import { env } from "../config/env";

export const generateToken = (payload: object) => {
  return jwt.sign(payload, env.JWT_SECRET, { expiresIn: "15m" });
};

export const verifyToken = (token: string) => {
  return jwt.verify(token, env.JWT_SECRET);
};

export const generateRefreshToken = (): { token: string; expiresAt: Date } => {
  const token = crypto.randomBytes(40).toString("hex");
  const expiresAt = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000); // 30 days
  return { token, expiresAt };
};

export const generatePhoneVerificationToken = (phone: string) => {
  return jwt.sign({ phone, purpose: "register" }, env.JWT_SECRET, {
    expiresIn: "15m",
  });
};

export const verifyPhoneVerificationToken = (token: string): { phone: string } => {
  const decoded = jwt.verify(token, env.JWT_SECRET) as {
    phone?: string;
    purpose?: string;
  };

  if (!decoded.phone || decoded.purpose !== "register") {
    throw new Error("Invalid or expired phone verification.");
  }

  return { phone: decoded.phone };
};
