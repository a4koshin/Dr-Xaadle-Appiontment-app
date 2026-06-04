import { Request, Response } from 'express';
import { homeService } from '../services/homeService';

export const homeController = {
  patientHome: async (req: Request, res: Response) => {
    try {
      const result = await homeService.getPatientHome(req.user!.id);

      return res.status(200).json({
        success: true,
        message: 'Patient home data retrieved.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  doctorHome: async (_req: Request, res: Response) => {
    try {
      const result = await homeService.getDoctorHome();

      return res.status(200).json({
        success: true,
        message: 'Doctor home data retrieved.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  doctorEarnings: async (req: Request, res: Response) => {
    try {
      const period = (req.query.period as string) || 'week';
      if (!['week', 'month', 'all'].includes(period)) {
        return res.status(400).json({
          success: false,
          message: 'period must be week, month, or all.',
        });
      }

      const result = await homeService.getDoctorEarnings(
        period as 'week' | 'month' | 'all',
      );

      return res.status(200).json({
        success: true,
        message: 'Doctor earnings retrieved.',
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