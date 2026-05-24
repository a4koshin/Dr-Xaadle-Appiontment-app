import { Router } from "express";
import { authController } from "../controllers/userController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { validate } from "../middlewares/validateMiddleware";
import { authRateLimit } from "../middlewares/rateLimitMiddleware";
import {
  RegisterSchema,
  LoginSchema,
  FcmTokenSchema,
  ForgotPasswordSchema,
  ResetPasswordSchema,
} from "../services/userService";

const router = Router();

router.post(
  "/register",
  authRateLimit,
  validate(RegisterSchema),
  authController.register,
);
router.post(
  "/login",
  authRateLimit,
  validate(LoginSchema),
  authController.login,
);
router.post("/logout", authController.logout);
router.get("/me", authMiddleware, authController.getMe);
router.patch(
  "/fcm-token",
  authMiddleware,
  validate(FcmTokenSchema),
  authController.updateFcmToken,
);
router.post(
  "/forgot-password",
  authRateLimit,
  validate(ForgotPasswordSchema),
  authController.forgotPassword,
);
router.post(
  "/reset-password",
  authRateLimit,
  validate(ResetPasswordSchema),
  authController.resetPassword,
);

export default router;
