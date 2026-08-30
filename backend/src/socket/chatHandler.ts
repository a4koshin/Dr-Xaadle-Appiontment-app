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
          const appointment = await chatService.assertChatAccess(
            appointmentId,
            userId,
            role,
          );
          const room = chatService.patientRoom(appointment.patientId);
          socket.join(room);
          socket.data.activePatientId = appointment.patientId;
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
      async ({ appointmentId }: { appointmentId?: string }) => {
        const userId = socket.data.userId as string | undefined;
        const role = socket.data.role as string | undefined;
        const activePatientId = socket.data.activePatientId as
          | string
          | undefined;

        if (activePatientId) {
          socket.leave(chatService.patientRoom(activePatientId));
          socket.data.activePatientId = undefined;
          console.log(
            `[Chat] ${socket.id} left ${chatService.patientRoom(activePatientId)}`,
          );
          return;
        }

        if (!userId || !role || !appointmentId) {
          return;
        }

        try {
          const appointment = await chatService.assertChatAccess(
            appointmentId,
            userId,
            role,
          );
          const room = chatService.patientRoom(appointment.patientId);
          socket.leave(room);
          console.log(`[Chat] ${socket.id} left ${room}`);
        } catch {
          // Ignore leave errors for closed appointments.
        }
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
          const appointment = await chatService.assertChatAccess(
            appointmentId,
            userId,
            role,
          );
          const saved = await chatService.createMessage(
            appointmentId,
            userId,
            role,
            message,
          );

          chat
            .to(chatService.patientRoom(appointment.patientId))
            .emit("new-message", saved);

          void chatService
            .sendNewMessagePush({
              senderId: userId,
              senderRole: role,
              senderName: saved.senderName ?? "New message",
              appointmentId: saved.appointmentId,
              patientId: saved.patientId,
              message: saved.message,
            })
            .catch((error) => {
              console.error("[Chat] FCM push failed:", error);
            });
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
