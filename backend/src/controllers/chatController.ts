import { Request, Response } from "express";
import { chatNotificationService } from "../services/chatNotificationService";
import { chatService } from "../services/chatService";
import {
  emitRealtimeChatMessage,
  getRecipientChatPresence,
} from "../socket/chatHandler";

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
      const since =
        typeof req.query.since === "string" ? req.query.since : undefined;
      const data = await chatService.getMessages(
        req.params.appointmentId as string,
        req.user!.id,
        req.user!.role as string,
        { since },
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

  createMessage: async (req: Request, res: Response) => {
    try {
      const data = await chatService.createMessage(
        req.params.appointmentId as string,
        req.user!.id,
        req.user!.role as string,
        req.body?.message as string,
        {
          clientMessageId: req.body?.clientMessageId as string | undefined,
          messageType: req.body?.messageType as string | undefined,
        },
      );

      emitRealtimeChatMessage(data);

      const recipientPresence = await getRecipientChatPresence(
        data.receiverId,
        data.conversationId,
      );

      void chatNotificationService
        .sendChatNotification({
          recipientId: data.receiverId,
          senderId: req.user!.id,
          senderRole: req.user!.role as string,
          senderName: data.senderName ?? "",
          conversationId: data.conversationId,
          appointmentId: data.appointmentId,
          messageId: data.id,
          recipientIsViewing: recipientPresence.viewing,
          recipientOnline: recipientPresence.online,
        })
        .catch((error) => {
          console.error("[Chat] FCM push failed:", error);
        });

      return res.status(201).json({
        success: true,
        message: "Message sent.",
        data,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  markRead: async (req: Request, res: Response) => {
    try {
      const data = await chatService.markConversationRead(
        req.params.appointmentId as string,
        req.user!.id,
        req.user!.role as string,
      );

      return res.status(200).json({
        success: true,
        message: "Messages marked as read.",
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
