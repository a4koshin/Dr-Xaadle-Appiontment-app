import { Request, Response } from 'express';
import { doctorService } from '../services/doctorService';

export const doctorController = {
  getProfile: async (_req: Request, res: Response) => {
    try {
      const result = await doctorService.getProfile();

      return res.status(200).json({
        success: true,
        message: 'Doctor profile retrieved.',
        data: result,
      });
    } catch (error: any) {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }
  },

  getSlots: async (req: Request, res: Response) => {
    try {
      const date = req.query.date as string;
      if (!date) {
        return res.status(400).json({
          success: false,
          message: 'date query param is required (YYYY-MM-DD).',
        });
      }

      const result = await doctorService.getAvailableSlots(date);

      return res.status(200).json({
        success: true,
        message: 'Available slots retrieved.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  updateAvailability: async (req: Request, res: Response) => {
    try {
      const result = await doctorService.updateAvailability(
        req.user!.id,
        req.body
      );

      return res.status(200).json({
        success: true,
        message: 'Availability updated.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  updateProfile: async (req: Request, res: Response) => {
    try {
      const result = await doctorService.updateProfile(
        req.user!.id,
        req.body
      );

      return res.status(200).json({
        success: true,
        message: 'Profile updated.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },
};