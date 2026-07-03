import { Request, Response } from 'express';
import { prescriptionRenewalService } from '../services/prescriptionRenewalService';

export const prescriptionRenewalController = {
  create: async (req: Request, res: Response) => {
    try {
      const result = await prescriptionRenewalService.createRequest(
        req.user!.id,
        req.body.prescriptionId,
        req.body.patientNote,
      );
      return res.status(201).json({
        success: true,
        message: 'Renewal request submitted.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },

  getMine: async (req: Request, res: Response) => {
    try {
      const result = await prescriptionRenewalService.getMyRequests(req.user!.id);
      return res.status(200).json({ success: true, data: result });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },

  getPending: async (_req: Request, res: Response) => {
    try {
      const result = await prescriptionRenewalService.getPendingForDoctor();
      return res.status(200).json({ success: true, data: result });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },

  approve: async (req: Request, res: Response) => {
    try {
      const result = await prescriptionRenewalService.approve(
        req.params.id as string,
        req.body?.doctorNote,
      );
      return res.status(200).json({
        success: true,
        message: 'Renewal approved and prescription issued.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },

  decline: async (req: Request, res: Response) => {
    try {
      const result = await prescriptionRenewalService.decline(
        req.params.id as string,
        req.body?.doctorNote,
      );
      return res.status(200).json({
        success: true,
        message: 'Renewal declined.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },
};
