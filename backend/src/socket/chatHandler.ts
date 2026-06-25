import { Server, Socket } from "socket.io";
import { chatService } from "../services/chatService";

export const initChatSocket = (io: Server): void => {
  const chat = io.of("/chat");

  chat.on("connection", (socket: Socket) => {
    socket.on(
      "authenticate",
      ({ userId, role }: { userId?: string; role?: string }) => {
        if (!userId || !role) {
          return;
        }
        socket.data.userId = userId;
        socket.data.role = role;
        console.log(`[Chat] ${socket.id} authenticated as ${userId} (${role})`);
      },
    );

    socket.on(
      "join-chat",
      async ({ appointmentId }: { appointmentId?: string }) => {
        const userId = socket.data.userId as string | undefined;
        const role = socket.data.role as string | undefined;

        if (!userId || !role || !appointmentId) {
          socket.emit("chat-error", {
            appointmentId,
            message: "Authentication required.",
          });
          return;
        }

        try {
          await chatService.assertChatAccess(appointmentId, userId, role);
          const room = `appointment:${appointmentId}`;
          socket.join(room);
          console.log(`[Chat] ${socket.id} joined ${room}`);
        } catch (error: any) {
          socket.emit("chat-error", {
            appointmentId,
            message: error.message ?? "Could not join chat.",
          });
        }
      },
    );

    socket.on(
      "leave-chat",
      ({ appointmentId }: { appointmentId?: string }) => {
        if (!appointmentId) {
          return;
        }
        const room = `appointment:${appointmentId}`;
        socket.leave(room);
        console.log(`[Chat] ${socket.id} left ${room}`);
      },
    );

    socket.on(
      "send-message",
      async ({
        appointmentId,
        message,
      }: {
        appointmentId?: string;
        message?: string;
      }) => {
        const userId = socket.data.userId as string | undefined;
        const role = socket.data.role as string | undefined;

        if (!userId || !role || !appointmentId || !message?.trim()) {
          return;
        }

        try {
          const saved = await chatService.createMessage(
            appointmentId,
            userId,
            role,
            message,
          );

          chat.to(`appointment:${appointmentId}`).emit("new-message", saved);
        } catch (error: any) {
          socket.emit("chat-error", {
            appointmentId,
            message: error.message ?? "Could not send message.",
          });
        }
      },
    );

    socket.on("disconnect", () => {
      console.log(`[Chat] ${socket.id} disconnected`);
    });
  });
};
