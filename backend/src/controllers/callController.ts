import { Request, Response } from "express";
import { callService } from "../services/callService";

export const callController = {
  getToken: async (req: Request, res: Response) => {
    try {
      const result = await callService.getCallToken(
        req.params.appointmentId as string,
        req.user!.id,
        req.user!.role as string,
      );

      return res.status(200).json({
        success: true,
        message: "Call token generated.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  endCall: async (req: Request, res: Response) => {
    try {
      const result = await callService.endCall(
        req.params.appointmentId as string,
        req.user!.id,
        req.user!.role as string,
      );

      return res.status(200).json({
        success: true,
        message: "Call ended.",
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
