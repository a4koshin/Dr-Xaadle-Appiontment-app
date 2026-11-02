import { Request, Response } from "express";
import {
  withAvCallFields,
  withAvCallFieldsList,
} from "../lib/avCallWindow";
import { appointmentService } from "../services/appointmentService";

export const appointmentController = {
  create: async (req: Request, res: Response) => {
    try {
      const result = await appointmentService.createAppointment(
        req.user!.id,
        req.body,
      );

      return res.status(201).json({
        success: true,
        message: "Slot reserved. Complete payment within 10 minutes to confirm.",
        data: withAvCallFields(result),
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getMy: async (req: Request, res: Response) => {
    try {
      const result = await appointmentService.getMyAppointments(req.user!.id);

      return res.status(200).json({
        success: true,
        message: "Appointments retrieved.",
        data: withAvCallFieldsList(result),
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getPending: async (_req: Request, res: Response) => {
    try {
      const result = await appointmentService.getPendingAppointments();

      return res.status(200).json({
        success: true,
        message: "Pending appointments retrieved.",
        data: withAvCallFieldsList(result),
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getAll: async (_req: Request, res: Response) => {
    try {
      const result = await appointmentService.getAllAppointments();

      return res.status(200).json({
        success: true,
        message: "All appointments retrieved.",
        data: withAvCallFieldsList(result),
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getById: async (req: Request, res: Response) => {
    try {
      const result = await appointmentService.getAppointmentById(
        req.params.id as string,
        req.user!.id,
        req.user!.role,
      );

      return res.status(200).json({
        success: true,
        message: "Appointment retrieved.",
        data: withAvCallFields(result),
      });
    } catch (error: any) {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }
  },

  approve: async (req: Request, res: Response) => {
    try {
      const result = await appointmentService.approveAppointment(
        req.params.id as string,
      );

      return res.status(200).json({
        success: true,
        message: "Appointment approved.",
        data: withAvCallFields(result),
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  decline: async (req: Request, res: Response) => {
    try {
      const result = await appointmentService.declineAppointment(
        req.params.id as string,
      );

      return res.status(200).json({
        success: true,
        message: "Appointment declined.",
        data: withAvCallFields(result),
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  cancel: async (req: Request, res: Response) => {
    try {
      const result = await appointmentService.cancelAppointment(
        req.params.id as string,
        req.user!.id,
        req.body,
      );

      return res.status(200).json({
        success: true,
        message: "Appointment cancelled.",
        data: withAvCallFields(result),
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  complete: async (req: Request, res: Response) => {
    try {
      const result = await appointmentService.completeAppointment(
        req.params.id as string,
      );

      return res.status(200).json({
        success: true,
        message: "Appointment marked as completed.",
        data: withAvCallFields(result),
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  reschedule: async (req: Request, res: Response) => {
    try {
      const result = await appointmentService.rescheduleAppointment(
        req.params.id as string,
        req.user!.id,
        req.body,
      );

      return res.status(200).json({
        success: true,
        message: "Appointment rescheduled.",
        data: withAvCallFields(result),
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },
};
