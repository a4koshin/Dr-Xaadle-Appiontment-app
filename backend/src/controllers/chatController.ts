import { Request, Response } from "express";
import { chatService } from "../services/chatService";

export const chatController = {
  listConversations: async (req: Request, res: Response) => {
    try {
      const data = await chatService.listConversations(
        req.user!.id,
        req.user!.role as string,
      );

      return res.status(200).json({
        success: true,
        message: "Conversations loaded.",
        data,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getMessages: async (req: Request, res: Response) => {
    try {
      const data = await chatService.getMessages(
        req.params.appointmentId as string,
        req.user!.id,
        req.user!.role as string,
      );

      return res.status(200).json({
        success: true,
        message: "Messages loaded.",
        data,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },
};
