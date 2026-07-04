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
      const result = await doctorService.updateAvailability(req.user!.id, req.body);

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
      const result = await doctorService.updateProfile(req.user!.id, req.body);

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

  updateAcceptingStatus: async (req: Request, res: Response) => {
    try {
      const result = await doctorService.updateAcceptingStatus(
        req.user!.id,
        req.body,
      );

      return res.status(200).json({
        success: true,
        message: 'Status updated.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getServices: async (_req: Request, res: Response) => {
    try {
      const result = await doctorService.getServices();

      return res.status(200).json({
        success: true,
        message: 'Services retrieved.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  createService: async (req: Request, res: Response) => {
    try {
      const result = await doctorService.createService(req.user!.id, req.body);

      return res.status(201).json({
        success: true,
        message: 'Service created.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  updateService: async (req: Request, res: Response) => {
    try {
      const result = await doctorService.updateService(
        req.user!.id,
        req.params.id as string,
        req.body,
      );

      return res.status(200).json({
        success: true,
        message: 'Service updated.',
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  deleteService: async (req: Request, res: Response) => {
    try {
      await doctorService.deleteService(req.user!.id, req.params.id as string);

      return res.status(200).json({
        success: true,
        message: 'Service deleted.',
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },
};
