import { Request, Response } from 'express';
import { waitlistService } from '../services/waitlistService';

export const waitlistController = {
  join: async (req: Request, res: Response) => {
    try {
      const result = await waitlistService.join(
        req.user!.id,
        req.body.date,
        req.body.notes,
      );
      return res.status(201).json({
        success: true,
        message: 'Added to waitlist. We will notify you if a slot opens.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },

  leave: async (req: Request, res: Response) => {
    try {
      await waitlistService.leave(req.user!.id, req.params.date as string);
      return res.status(200).json({
        success: true,
        message: 'Removed from waitlist.',
      });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },

  status: async (req: Request, res: Response) => {
    try {
      const date = req.query.date as string;
      const result = await waitlistService.getStatus(req.user!.id, date);
      return res.status(200).json({ success: true, data: result });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },

  getMy: async (req: Request, res: Response) => {
    try {
      const result = await waitlistService.getMyWaitlist(req.user!.id);
      return res.status(200).json({ success: true, data: result });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },
};
