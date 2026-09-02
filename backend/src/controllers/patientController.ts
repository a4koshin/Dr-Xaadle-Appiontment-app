import { Request, Response } from 'express';
import { patientService } from '../services/patientService';

export const patientController = {
  list: async (_req: Request, res: Response) => {
    try {
      const result = await patientService.listForDoctor();

      return res.status(200).json({
        success: true,
        message: 'Patients retrieved.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getHistory: async (req: Request, res: Response) => {
    try {
      const result = await patientService.getPatientHistory(
        req.params.patientId as string,
      );

      return res.status(200).json({
        success: true,
        message: 'Patient history retrieved.',
        data: result,
      });
    } catch (error: any) {
      const status = error.message === 'Patient not found.' ? 404 : 400;
      return res.status(status).json({
        success: false,
        message: error.message,
      });
    }
  },
};
