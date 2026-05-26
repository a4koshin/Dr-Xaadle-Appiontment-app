import dotenv from "dotenv";

dotenv.config();

export const env = {
  DATABASE_URL: process.env.DATABASE_URL || "",
  PORT: process.env.PORT || 4000,
  JWT_SECRET: process.env.JWT_SECRET || "secret",
  JWT_REFRESH_SECRET: process.env.JWT_REFRESH_SECRET || "refresh_secret",

  EMAIL_USER: process.env.EMAIL_USER,
  EMAIL_PASS: process.env.EMAIL_PASS,

  AGORA_APP_ID: process.env.AGORA_APP_ID,
  AGORA_APP_CERT: process.env.AGORA_APP_CERT,
  FIREBASE_SERVER_KEY: process.env.FIREBASE_SERVER_KEY,
};
