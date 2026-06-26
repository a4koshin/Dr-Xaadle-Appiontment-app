import rateLimit from "express-rate-limit";

export const globalRateLimit = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 100000000,
  message: {
    success: false,
    message: "Too many requests. Please try again later.",
  },
});

export const authRateLimit = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 1000000,
  message: {
    success: false,
    message: "Too many login attempts. Try again later.",
  },
});
