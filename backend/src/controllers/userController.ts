import { Request, Response } from "express";
import { env } from "../config/env";
import { authService } from "../services/userService";

export const authController = {
  register: async (req: Request, res: Response) => {
    try {
      const result = await authService.register(req.body);

      return res.status(201).json({
        success: true,
        message: "Registration successful.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  sendPhoneOtp: async (req: Request, res: Response) => {
    try {
      const result = await authService.sendPhoneOtp(req.body);

      return res.status(200).json({
        success: true,
        message: result.message,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  verifyPhoneOtp: async (req: Request, res: Response) => {
    try {
      const result = await authService.verifyPhoneOtp(req.body);

      return res.status(200).json({
        success: true,
        message:
          req.body.purpose === "register"
            ? "Phone verified. Complete your registration."
            : "Login successful.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  logout: async (req: Request, res: Response) => {
    try {
      const authHeader = req.headers.authorization;
      const accessToken =
        authHeader?.startsWith("Bearer ") ? authHeader.split(" ")[1] : undefined;

      await authService.logout(
        req.user!.id,
        accessToken,
        req.body?.refreshToken,
        req.body?.logoutAll === true,
        {
          fcmToken: req.body?.fcmToken,
          deviceId: req.body?.deviceId,
        },
      );

      return res.status(200).json({
        success: true,
        message: "Logout successful.",
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  refresh: async (req: Request, res: Response) => {
    try {
      const result = await authService.refreshAccessToken(req.body.refreshToken);

      return res.status(200).json({
        success: true,
        message: "Token refreshed.",
        data: result,
      });
    } catch (error: any) {
      return res.status(401).json({
        success: false,
        message: error.message,
      });
    }
  },

  getMe: async (req: Request, res: Response) => {
    try {
      const user = await authService.getMe(req.user!.id);

      return res.status(200).json({
        success: true,
        message: "Profile retrieved.",
        data: user,
      });
    } catch (error: any) {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }
  },

  updateProfile: async (req: Request, res: Response) => {
    try {
      const user = await authService.updateProfile(req.user!.id, req.body);

      return res.status(200).json({
        success: true,
        message: "Profile updated.",
        data: user,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  updateFcmToken: async (req: Request, res: Response) => {
    try {
      const result = await authService.updateFcmToken(
        req.user!.id,
        req.body.fcmToken,
        {
          platform: req.body.platform,
          deviceId: req.body.deviceId,
        },
      );

      return res.status(200).json({
        success: true,
        message: "FCM token updated.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  unregisterFcmToken: async (req: Request, res: Response) => {
    try {
      await authService.unregisterFcmToken(req.user!.id, {
        fcmToken: req.body?.fcmToken,
        deviceId: req.body?.deviceId,
      });

      return res.status(200).json({
        success: true,
        message: "Device token removed.",
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  updateVoipToken: async (req: Request, res: Response) => {
    try {
      const result = await authService.updateVoipToken(
        req.user!.id,
        req.body.token,
        { deviceId: req.body.deviceId },
      );
      return res.status(200).json({
        success: true,
        message: "VoIP token updated.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  unregisterVoipToken: async (req: Request, res: Response) => {
    try {
      await authService.unregisterVoipToken(req.user!.id, {
        token: req.body?.token,
        deviceId: req.body?.deviceId,
      });
      return res.status(200).json({
        success: true,
        message: "VoIP token removed.",
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  forgotPassword: async (req: Request, res: Response) => {
    try {
      const result = await authService.forgotPassword(req.body);

      return res.status(200).json({
        success: true,
        message: result.message,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  resetPassword: async (req: Request, res: Response) => {
    try {
      const result = await authService.resetPassword(req.body);

      return res.status(200).json({
        success: true,
        message: result.message,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  googleConfig: async (_req: Request, res: Response) => {
    return res.status(200).json({
      success: true,
      data: {
        webClientId: env.GOOGLE_WEB_CLIENT_ID || null,
        iosClientId: env.GOOGLE_CLIENT_ID_IOS || null,
        androidClientId: env.GOOGLE_CLIENT_ID_ANDRIOD || null,
      },
    });
  },

  googleAuth: async (req: Request, res: Response) => {
    try {
      const result = await authService.googleAuth(req.body.idToken);

      return res.status(200).json({
        success: true,
        message: result.isNewUser
          ? "Account created with Google."
          : "Google sign-in successful.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  deleteAccount: async (req: Request, res: Response) => {
    try {
      const authHeader = req.headers.authorization;
      const accessToken =
        authHeader?.startsWith("Bearer ") ? authHeader.split(" ")[1] : undefined;

      const result = await authService.deleteAccount(
        req.user!.id,
        req.body,
        accessToken,
        req.body?.refreshToken,
      );

      return res.status(200).json({
        success: true,
        message: result.message,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },
};
