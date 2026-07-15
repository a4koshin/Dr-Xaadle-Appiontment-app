import prisma from "../config/prisma";
import type { Appointment, ChatMessage } from "../generated/prisma/client";
import { AppointmentStatus } from "../generated/prisma/enums";

/** Free messaging — not gated on doctor approval. Block only ended visits. */
const CHAT_BLOCKED_STATUSES: AppointmentStatus[] = [
  AppointmentStatus.DECLINED,
  AppointmentStatus.CANCELLED,
];

const CHAT_LIST_STATUSES: AppointmentStatus[] = [
  AppointmentStatus.PENDING,
  AppointmentStatus.APPROVED,
  AppointmentStatus.COMPLETED,
];

type ConversationAppointment = Appointment & {
  patient: { id: string; fullName: string };
  chatMessages: ChatMessage[];
};

async function assertChatAccess(
  appointmentId: string,
  userId: string,
  role: string,
) {
  const appointment = await prisma.appointment.findUnique({
    where: { id: appointmentId },
    include: {
      patient: { select: { id: true, fullName: true } },
    },
  });

  if (!appointment) {
    throw new Error("Appointment not found.");
  }

  if (CHAT_BLOCKED_STATUSES.includes(appointment.status)) {
    throw new Error("Chat is not available for this appointment.");
  }

  if (role === "PATIENT" && appointment.patientId !== userId) {
    throw new Error("Access denied.");
  }

  return appointment;
}

function serializeMessage(message: {
  id: string;
  appointmentId: string;
  senderId: string;
  message: string;
  createdAt: Date;
}) {
  return {
    id: message.id,
    appointmentId: message.appointmentId,
    senderId: message.senderId,
    message: message.message,
    createdAt: message.createdAt.toISOString(),
  };
}

export const chatService = {
  assertChatAccess,

  listConversations: async (userId: string, role: string) => {
    const where =
      role === "PATIENT"
        ? {
            patientId: userId,
            status: { in: CHAT_LIST_STATUSES },
          }
        : { status: { in: CHAT_LIST_STATUSES } };

    const appointments = (await prisma.appointment.findMany({
      where,
      orderBy: { scheduledAt: "desc" },
      include: {
        patient: { select: { id: true, fullName: true } },
        chatMessages: {
          orderBy: { createdAt: "desc" },
          take: 1,
        },
      },
    })) as ConversationAppointment[];

    return appointments.map((appointment) => {
      const lastMessage = appointment.chatMessages[0] ?? null;
      return {
        appointmentId: appointment.id,
        scheduledAt: appointment.scheduledAt.toISOString(),
        patientId: appointment.patientId,
        patientName: appointment.patient.fullName,
        lastMessage: lastMessage?.message ?? null,
        lastMessageAt: lastMessage?.createdAt.toISOString() ?? null,
      };
    });
  },

  getMessages: async (
    appointmentId: string,
    userId: string,
    role: string,
    limit = 100,
  ) => {
    await assertChatAccess(appointmentId, userId, role);

    const messages = await prisma.chatMessage.findMany({
      where: { appointmentId },
      orderBy: { createdAt: "asc" },
      take: limit,
    });

    return messages.map(serializeMessage);
  },

  createMessage: async (
    appointmentId: string,
    senderId: string,
    role: string,
    message: string,
  ) => {
    await assertChatAccess(appointmentId, senderId, role);

    const trimmed = message.trim();
    if (!trimmed) {
      throw new Error("Message cannot be empty.");
    }
    if (trimmed.length > 2000) {
      throw new Error("Message is too long.");
    }

    const saved = await prisma.chatMessage.create({
      data: {
        appointmentId,
        senderId,
        message: trimmed,
      },
    });

    return serializeMessage(saved);
  },
};
