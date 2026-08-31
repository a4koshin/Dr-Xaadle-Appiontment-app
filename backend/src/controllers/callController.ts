import { Request, Response } from "express";
import { getIceServers } from "../lib/iceServers";
import { audioCallService, callEnvelope } from "../services/audioCallService";
import { callService } from "../services/callService";
import { respondToIncomingCall } from "../socket/audioCallHandler";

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
    getIceServers: async (_req: Request, res: Response) => {
      return res.status(200).json({
        success: true,
        message: "ICE servers.",
        data: { iceServers: getIceServers() },
      });
    },

    listHistory: async (req: Request, res: Response) => {
      try {
        const data = await audioCallService.listHistory(req.user!.id);
        return res.status(200).json({
          success: true,
          message: "Call history.",
          data,
        });
      } catch (error: any) {
        return res.status(400).json({
          success: false,
          message: error.message,
        });
      }
    },

    respondIncoming: async (req: Request, res: Response) => {
      try {
        const action = req.body?.action === "busy" ? "busy" : "declined";
        const data = await respondToIncomingCall(
          req.params.callId as string,
          req.user!.id,
          action,
        );
        return res.status(200).json({
          success: true,
          message: action === "busy" ? "Call marked busy." : "Call declined.",
          data: callEnvelope(data),
        });
      } catch (error: any) {
        const status = error.message === "Call not found." ? 404 : 400;
        return res.status(status).json({
          success: false,
          message: error.message,
        });
      }
    },
  };
