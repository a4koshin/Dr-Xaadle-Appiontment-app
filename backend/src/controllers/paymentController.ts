import { Request, Response } from "express";
import { paymentService } from "../services/paymentService";

export const paymentController = {
  initiate: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.initiatePayment(
        req.user!.id,
        req.body,
      );

      return res.status(201).json({
        success: true,
        message: "Payment initiated. OTP sent to your phone.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  confirm: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.confirmPayment(req.body);

      return res.status(200).json({
        success: true,
        message: "Payment processed.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  webhook: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.handleWebhook(req.body);

      return res.status(200).json(result);
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getReceipt: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.getReceipt(
        req.params.appointmentId as string,
        req.user!.id,
      );

      return res.status(200).json({
        success: true,
        message: "Receipt retrieved.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  refund: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.refundPayment(
        req.params.appointmentId as string,
      );

      return res.status(200).json({
        success: true,
        message: "Payment refunded.",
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
