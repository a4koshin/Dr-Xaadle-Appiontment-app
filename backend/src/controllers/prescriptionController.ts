import { Request, Response } from 'express';
import { prescriptionService } from '../services/prescriptionService';

export const prescriptionController = {
  create: async (req: Request, res: Response) => {
    try {
      const result = await prescriptionService.createPrescription(
        req.params.appointmentId as string,
        req.body
      );

      return res.status(201).json({
        success: true,
        message: 'Prescription issued and sent to patient.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  get: async (req: Request, res: Response) => {
    try {
      const result = await prescriptionService.getPrescription(
        req.params.appointmentId as string,
        req.user!.id,
        req.user!.role
      );

      return res.status(200).json({
        success: true,
        message: 'Prescription retrieved.',
        data: result,
      });
    } catch (error: any) {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }
  },
};