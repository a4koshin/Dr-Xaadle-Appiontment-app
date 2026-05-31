import { Request, Response } from "express";
import { notificationService } from "../services/notificationService";

export const notificationController = {
  getNotifications: async (req: Request, res: Response) => {
    try {
      const result = await notificationService.getNotifications(req.user!.id);

      return res.status(200).json({
        success: true,
        message: "Notifications retrieved.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  markAllRead: async (req: Request, res: Response) => {
    try {
      await notificationService.markAllRead(req.user!.id);

      return res.status(200).json({
        success: true,
        message: "All notifications marked as read.",
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  markOneRead: async (req: Request, res: Response) => {
    try {
      await notificationService.markOneRead(req.params.id as string, req.user!.id);

      return res.status(200).json({
        success: true,
        message: "Notification marked as read.",
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },
};
