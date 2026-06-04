import { Request, Response } from 'express';
import { patientService } from '../services/patientService';

export const patientController = {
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
