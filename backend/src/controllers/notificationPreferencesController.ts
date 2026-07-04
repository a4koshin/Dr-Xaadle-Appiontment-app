import { Request, Response } from 'express';
import { notificationPreferencesService } from '../services/notificationPreferencesService';

export const notificationPreferencesController = {
  getMine: async (req: Request, res: Response) => {
    try {
      const result = await notificationPreferencesService.getMyPreferences(
        req.user!.id,
      );
      return res.status(200).json({
        success: true,
        message: 'Notification preferences retrieved.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },

  updateMine: async (req: Request, res: Response) => {
    try {
      const result = await notificationPreferencesService.upsertMyPreferences(
        req.user!.id,
        req.body,
      );
      return res.status(200).json({
        success: true,
        message: 'Notification preferences saved.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },
};
