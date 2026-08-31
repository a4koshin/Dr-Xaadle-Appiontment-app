import { Router } from "express";
import { authController } from "../controllers/userController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { validate } from "../middlewares/validateMiddleware";
import { authRateLimit } from "../middlewares/rateLimitMiddleware";
import {
  RegisterSchema,
  SendPhoneOtpSchema,
  VerifyPhoneOtpSchema,
  FcmTokenSchema,
  VoipTokenSchema,
  UnregisterVoipTokenSchema,
  UnregisterFcmTokenSchema,
  ForgotPasswordSchema,
  ResetPasswordSchema,
  RefreshTokenSchema,
  LogoutSchema,
  GoogleAuthSchema,
  UpdateProfileSchema,
  DeleteAccountSchema,
} from "../services/userService";

const router = Router();

router.get("/google-config", authController.googleConfig);
router.post(
  "/phone/send-otp",
  authRateLimit,
  validate(SendPhoneOtpSchema),
  authController.sendPhoneOtp,
);
router.post(
  "/phone/verify-otp",
  authRateLimit,
  validate(VerifyPhoneOtpSchema),
  authController.verifyPhoneOtp,
);
router.post("/register", authRateLimit, validate(RegisterSchema), authController.register);
router.post(
  "/google",
  authRateLimit,
  validate(GoogleAuthSchema),
  authController.googleAuth,
);
router.post(
  "/logout",
  authMiddleware,
  validate(LogoutSchema),
  authController.logout,
);
router.post("/refresh", validate(RefreshTokenSchema), authController.refresh);
router.get("/me", authMiddleware, authController.getMe);
router.patch(
  "/me",
  authMiddleware,
  validate(UpdateProfileSchema),
  authController.updateProfile,
);
router.delete(
  "/me",
  authMiddleware,
  validate(DeleteAccountSchema),
  authController.deleteAccount,
);
router.patch("/fcm-token", authMiddleware, validate(FcmTokenSchema), authController.updateFcmToken);
router.delete(
  "/fcm-token",
  authMiddleware,
  validate(UnregisterFcmTokenSchema),
  authController.unregisterFcmToken,
);
router.patch("/voip-token", authMiddleware, validate(VoipTokenSchema), authController.updateVoipToken);
router.delete(
  "/voip-token",
  authMiddleware,
  validate(UnregisterVoipTokenSchema),
  authController.unregisterVoipToken,
);
router.post("/forgot-password", authRateLimit, validate(ForgotPasswordSchema), authController.forgotPassword);
router.post("/reset-password", authRateLimit, validate(ResetPasswordSchema), authController.resetPassword);

export default router;
