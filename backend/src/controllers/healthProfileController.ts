import { Request, Response } from 'express';
import { healthProfileService } from '../services/healthProfileService';

export const healthProfileController = {
  getMine: async (req: Request, res: Response) => {
    try {
      const profile = await healthProfileService.getMyProfile(req.user!.id);
      return res.status(200).json({ success: true, data: profile });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },

  upsertMine: async (req: Request, res: Response) => {
    try {
      const profile = await healthProfileService.upsertMyProfile(
        req.user!.id,
        req.body,
      );
      return res.status(200).json({
        success: true,
        message: 'Health profile saved.',
        data: profile,
      });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },

  getPatient: async (req: Request, res: Response) => {
    try {
      const profile = await healthProfileService.getPatientProfile(
        req.params.patientId as string,
      );
      return res.status(200).json({ success: true, data: profile });
    } catch (error: any) {
      return res.status(404).json({ success: false, message: error.message });
    }
  },
};
