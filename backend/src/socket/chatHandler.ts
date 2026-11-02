import { Namespace, Server, Socket } from "socket.io";
import { authenticateSocketToken, tokenFromHandshake } from "../lib/socketAuth";
import { chatNotificationService } from "../services/chatNotificationService";
import { chatService } from "../services/chatService";
import { presenceService } from "../services/presenceService";

const TYPING_IDLE_MS = 6000;
const typingTimeouts = new Map<string, ReturnType<typeof setTimeout>>();

function typingKey(userId: string, conversationId: string) {
  return `${userId}:${conversationId}`;
}

function clearTypingTimeout(userId: string, conversationId: string) {
  const key = typingKey(userId, conversationId);
  const timeout = typingTimeouts.get(key);
  if (timeout) {
    clearTimeout(timeout);
    typingTimeouts.delete(key);
  }
}

let chatNamespace: Namespace | null = null;

export function emitRealtimeChatMessage(saved: {
  conversationId: string;
  receiverId: string;
  senderId: string;
}) {
  if (!chatNamespace) {
    return;
  }
  chatNamespace
    .to(chatService.conversationRoom(saved.conversationId))
    .to(chatService.userRoom(saved.receiverId))
    .emit("new-message", saved);
}

export function emitConversationRead(payload: {
  conversationId: string;
  appointmentId: string;
  readerId: string;
  senderIds: string[];
}) {
  if (!chatNamespace) {
    return;
  }
  for (const senderId of payload.senderIds) {
    if (senderId === payload.readerId) {
      continue;
    }
    chatNamespace.to(chatService.userRoom(senderId)).emit("message-read", {
      conversationId: payload.conversationId,
      appointmentId: payload.appointmentId,
      readerId: payload.readerId,
    });
  }
}

export async function isUserViewingConversation(
  userId: string,
  conversationId: string,
): Promise<boolean> {
  const presence = await getRecipientChatPresence(userId, conversationId);
  return presence.viewing;
}

export async function isUserOnlineOnChat(userId: string): Promise<boolean> {
  const presence = await getRecipientChatPresence(userId);
  return presence.online;
}

export async function getRecipientChatPresence(
  userId: string,
  conversationId?: string,
): Promise<{ online: boolean; viewing: boolean }> {
  if (!chatNamespace) {
    return { online: false, viewing: false };
  }
  const sockets = await chatNamespace
    .in(chatService.userRoom(userId))
    .fetchSockets();
  return {
    online: sockets.length > 0,
    viewing:
      conversationId != null &&
      sockets.some(
        (socket) => socket.data?.activeConversationId === conversationId,
      ),
  };
}

export const initChatSocket = (io: Server): void => {
  const chat = io.of("/chat");
  chatNamespace = chat;

  chat.use(async (socket, next) => {
    try {
      const user = await authenticateSocketToken(tokenFromHandshake(socket));
      socket.data.userId = user.id;
      socket.data.role = user.role;
      next();
    } catch (error: unknown) {
      const message =
        error instanceof Error ? error.message : "Unauthorized.";
      next(new Error(message));
    }
  });

  chat.on("connection", (socket: Socket) => {
    const userId = socket.data.userId as string;
    const role = socket.data.role as string;
    socket.join(chatService.userRoom(userId));

    void presenceService.connect(userId, socket.id).then((result) => {
      if (result.becameOnline) {
        chat
          .to(presenceService.presenceRoom(userId))
          .except(socket.id)
          .emit("presence", result.snapshot);
      }
    });

    socket.on(
      "join-chat",
      async ({ appointmentId }: { appointmentId?: string }) => {
        if (!appointmentId) {
          socket.emit("chat-error", {
            appointmentId,
            message: "Appointment is required.",
          });
          return;
        }

        try {
          const appointment = await chatService.assertChatAccess(
            appointmentId,
            userId,
            role,
          );
          const conversationRoom = chatService.conversationRoom(
            appointment.patientId,
          );
          socket.join(conversationRoom);
          socket.data.activeAppointmentId = appointmentId;
          socket.data.activeConversationId = appointment.patientId;

          const peerUserId =
            role === "PATIENT"
              ? await chatService.findDoctorUserId()
              : appointment.patientId;
          const previousWatch = socket.data.watchingUserId as
            | string
            | undefined;
          if (previousWatch && previousWatch !== peerUserId) {
            socket.leave(presenceService.presenceRoom(previousWatch));
          }
          socket.join(presenceService.presenceRoom(peerUserId));
          socket.data.watchingUserId = peerUserId;
          socket.emit(
            "presence",
            await presenceService.snapshot(peerUserId),
          );

          const read = await chatService.markConversationRead(
            appointmentId,
            userId,
            role,
          );
          if (read.messageIds.length > 0) {
            for (const senderId of read.senderIds) {
              chat.to(chatService.userRoom(senderId)).emit("message-read", {
                appointmentId,
                conversationId: appointment.patientId,
                messageIds: read.messageIds,
                readerId: userId,
              });
            }
          }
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
        const activeConversationId = socket.data.activeConversationId as
          | string
          | undefined;

        if (activeConversationId) {
          clearTypingTimeout(userId, activeConversationId);
          chat
            .to(chatService.conversationRoom(activeConversationId))
            .except(socket.id)
            .emit("typing", {
              conversationId: activeConversationId,
              userId,
              role,
              typing: false,
            });
          socket.leave(chatService.conversationRoom(activeConversationId));
          socket.data.activeConversationId = undefined;
          socket.data.activeAppointmentId = undefined;
        }

        const watchingUserId = socket.data.watchingUserId as
          | string
          | undefined;
        if (watchingUserId) {
          socket.leave(presenceService.presenceRoom(watchingUserId));
          socket.data.watchingUserId = undefined;
        }

        if (activeConversationId || !appointmentId) {
          return;
        }

        try {
          const appointment = await chatService.assertChatAccess(
            appointmentId,
            userId,
            role,
          );
          socket.leave(chatService.conversationRoom(appointment.patientId));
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
        clientMessageId,
        messageType,
      }: {
        appointmentId?: string;
        message?: string;
        clientMessageId?: string;
        messageType?: string;
      }) => {
        if (!appointmentId || !message?.trim()) {
          socket.emit("message-ack", {
            ok: false,
            clientMessageId,
            appointmentId,
            message: "Message cannot be empty.",
          });
          return;
        }

        try {
          const saved = await chatService.createMessage(
            appointmentId,
            userId,
            role,
            message,
            { clientMessageId, messageType },
          );

          socket.emit("message-ack", {
            ok: true,
            clientMessageId: saved.clientMessageId,
            message: saved,
          });

          chat
            .to(chatService.conversationRoom(saved.conversationId))
            .to(chatService.userRoom(saved.receiverId))
            .except(socket.id)
            .emit("new-message", saved);

          const recipientPresence = await getRecipientChatPresence(
            saved.receiverId,
            saved.conversationId,
          );
          if (recipientPresence.online) {
            const delivered = await chatService.markDelivered(
              saved.id,
              saved.receiverId,
            );
            if (delivered) {
              chat
                .to(chatService.userRoom(userId))
                .emit("message-delivered", {
                  messageId: delivered.id,
                  clientMessageId: delivered.clientMessageId,
                  deliveredAt: delivered.deliveredAt,
                });
            }
          }

          void chatNotificationService
            .sendChatNotification({
              recipientId: saved.receiverId,
              senderId: userId,
              senderRole: role,
              senderName: saved.senderName ?? "",
              conversationId: saved.conversationId,
              appointmentId: saved.appointmentId,
              messageId: saved.id,
              recipientIsViewing: recipientPresence.viewing,
              recipientOnline: recipientPresence.online,
            })
            .catch((error) => {
              console.error("[Chat] FCM push failed:", error);
            });
        } catch (error: any) {
          socket.emit("message-ack", {
            ok: false,
            clientMessageId,
            appointmentId,
            message: error.message ?? "Could not send message.",
          });
          socket.emit("chat-error", {
            appointmentId,
            clientMessageId,
            message: error.message ?? "Could not send message.",
          });
        }
      },
    );

    socket.on(
      "mark-read",
      async ({ appointmentId }: { appointmentId?: string }) => {
        if (!appointmentId) {
          return;
        }

        try {
          const appointment = await chatService.assertChatAccess(
            appointmentId,
            userId,
            role,
          );
          const read = await chatService.markConversationRead(
            appointmentId,
            userId,
            role,
          );
          if (read.messageIds.length === 0) {
            return;
          }
          for (const senderId of read.senderIds) {
            chat.to(chatService.userRoom(senderId)).emit("message-read", {
              appointmentId,
              conversationId: appointment.patientId,
              messageIds: read.messageIds,
              readerId: userId,
            });
          }
        } catch (error: any) {
          socket.emit("chat-error", {
            appointmentId,
            message: error.message ?? "Could not mark messages read.",
          });
        }
      },
    );

    socket.on(
      "ack-delivered",
      async ({ messageIds }: { messageIds?: string[] }) => {
        if (!Array.isArray(messageIds) || messageIds.length === 0) {
          return;
        }

        const delivered = await chatService.markDeliveredMany(
          messageIds,
          userId,
        );
        for (const item of delivered) {
          chat.to(chatService.userRoom(item.senderId)).emit(
            "message-delivered",
            {
              messageId: item.id,
              clientMessageId: item.clientMessageId,
              deliveredAt: item.deliveredAt,
            },
          );
        }
      },
    );

    const handleTyping = async (
      appointmentId: string | undefined,
      typing: boolean,
    ) => {
      if (!appointmentId) {
        return;
      }
      try {
        const appointment = await chatService.assertChatAccess(
          appointmentId,
          userId,
          role,
        );
        const conversationId = appointment.patientId;
        if (typing) {
          clearTypingTimeout(userId, conversationId);
          typingTimeouts.set(
            typingKey(userId, conversationId),
            setTimeout(() => {
              typingTimeouts.delete(typingKey(userId, conversationId));
              chat
                .to(chatService.conversationRoom(conversationId))
                .except(socket.id)
                .emit("typing", {
                  conversationId,
                  userId,
                  role,
                  typing: false,
                });
            }, TYPING_IDLE_MS),
          );
        } else {
          clearTypingTimeout(userId, conversationId);
        }

        chat
          .to(chatService.conversationRoom(conversationId))
          .except(socket.id)
          .emit("typing", {
            conversationId,
            userId,
            role,
            typing,
          });
      } catch (error: unknown) {
        const message =
          error instanceof Error ? error.message : "Access denied.";
        socket.emit("chat-error", {
          appointmentId,
          message,
        });
      }
    };

    socket.on(
      "typing:start",
      async ({ appointmentId }: { appointmentId?: string }) => {
        await handleTyping(appointmentId, true);
      },
    );

    socket.on(
      "typing:stop",
      async ({ appointmentId }: { appointmentId?: string }) => {
        await handleTyping(appointmentId, false);
      },
    );

    socket.on("disconnect", async () => {
      const conversationId = socket.data.activeConversationId as
        | string
        | undefined;
      if (conversationId) {
        clearTypingTimeout(userId, conversationId);
        chat
          .to(chatService.conversationRoom(conversationId))
          .except(socket.id)
          .emit("typing", {
            conversationId,
            userId,
            role,
            typing: false,
          });
      }
      // Always clear viewing state so FCM is not suppressed after a bad leave.
      socket.data.activeConversationId = undefined;
      socket.data.activeAppointmentId = undefined;

      const result = await presenceService.disconnect(userId, socket.id);
      if (result.becameOffline) {
        chat
          .to(presenceService.presenceRoom(userId))
          .emit("presence", result.snapshot);
      }
    });
  });
};
