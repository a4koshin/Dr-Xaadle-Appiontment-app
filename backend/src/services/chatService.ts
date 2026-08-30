import prisma from "../config/prisma";
import type { Appointment, ChatMessage } from "../generated/prisma/client";
import { AppointmentStatus } from "../generated/prisma/enums";
import { FcmTitles, sendPushNotification } from "../lib/fcm";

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
  patient: { id: string; fullName: string; avatarUrl: string | null };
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
      patient: { select: { id: true, fullName: true, avatarUrl: true } },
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

async function findChatEligibleAppointmentIds(patientId: string) {
  const appointments = await prisma.appointment.findMany({
    where: {
      patientId,
      status: { in: CHAT_LIST_STATUSES },
    },
    select: { id: true },
  });
  return appointments.map((appointment) => appointment.id);
}

function serializeMessage(
  message: {
    id: string;
    appointmentId: string;
    senderId: string;
    message: string;
    createdAt: Date;
  },
  patientId: string,
  senderName?: string,
) {
  return {
    id: message.id,
    appointmentId: message.appointmentId,
    patientId,
    senderId: message.senderId,
    senderName: senderName ?? null,
    message: message.message,
    createdAt: message.createdAt.toISOString(),
  };
}

function pickPrimaryAppointment(appointments: ConversationAppointment[]) {
  const withMessages = appointments.filter(
    (appointment) => appointment.chatMessages.length > 0,
  );

  const candidates =
    withMessages.length > 0 ? withMessages : appointments;

  return candidates.reduce((best, current) => {
    const bestTime =
      best.chatMessages[0]?.createdAt?.getTime() ??
      best.scheduledAt.getTime();
    const currentTime =
      current.chatMessages[0]?.createdAt?.getTime() ??
      current.scheduledAt.getTime();
    return currentTime > bestTime ? current : best;
  });
}

export const chatService = {
  assertChatAccess,

  patientRoom: (patientId: string) => `patient:${patientId}`,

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
        patient: { select: { id: true, fullName: true, avatarUrl: true } },
        chatMessages: {
          orderBy: { createdAt: "desc" },
          take: 1,
        },
      },
    })) as ConversationAppointment[];

    // WhatsApp-style: one thread per patient (patient ↔ doctor).
    const byPatient = new Map<string, ConversationAppointment[]>();
    for (const appointment of appointments) {
      const list = byPatient.get(appointment.patientId) ?? [];
      list.push(appointment);
      byPatient.set(appointment.patientId, list);
    }

    const conversations = [...byPatient.entries()].map(
      ([, patientAppointments]) => {
        const primary = pickPrimaryAppointment(patientAppointments);
        const lastMessageAcross = patientAppointments
          .map((appointment) => appointment.chatMessages[0] ?? null)
          .filter((message): message is ChatMessage => message != null)
          .sort(
            (a, b) => b.createdAt.getTime() - a.createdAt.getTime(),
          )[0];

        return {
          appointmentId: primary.id,
          scheduledAt: primary.scheduledAt.toISOString(),
          patientId: primary.patientId,
          patientName: primary.patient.fullName,
          patientAvatarUrl: primary.patient.avatarUrl,
          lastMessage: lastMessageAcross?.message ?? null,
          lastMessageAt: lastMessageAcross?.createdAt.toISOString() ?? null,
        };
      },
    );

    conversations.sort((a, b) => {
      const aTime = a.lastMessageAt
        ? new Date(a.lastMessageAt).getTime()
        : new Date(a.scheduledAt).getTime();
      const bTime = b.lastMessageAt
        ? new Date(b.lastMessageAt).getTime()
        : new Date(b.scheduledAt).getTime();
      return bTime - aTime;
    });

    return conversations;
  },

  getMessages: async (
    appointmentId: string,
    userId: string,
    role: string,
    limit = 200,
  ) => {
    const appointment = await assertChatAccess(appointmentId, userId, role);
    const appointmentIds = await findChatEligibleAppointmentIds(
      appointment.patientId,
    );

    if (appointmentIds.length === 0) {
      return [];
    }

    const messages = await prisma.chatMessage.findMany({
      where: { appointmentId: { in: appointmentIds } },
      orderBy: { createdAt: "asc" },
      take: limit,
    });

    return messages.map((message) =>
      serializeMessage(message, appointment.patientId),
    );
  },

  createMessage: async (
    appointmentId: string,
    senderId: string,
    role: string,
    message: string,
  ) => {
    const appointment = await assertChatAccess(appointmentId, senderId, role);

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

    const sender = await prisma.user.findUnique({
      where: { id: senderId },
      select: { fullName: true },
    });

    return serializeMessage(
      saved,
      appointment.patientId,
      sender?.fullName,
    );
  },

  sendNewMessagePush: async ({
    senderId,
    senderRole,
    senderName,
    appointmentId,
    patientId,
    message,
  }: {
    senderId: string;
    senderRole: string;
    senderName: string;
    appointmentId: string;
    patientId: string;
    message: string;
  }) => {
    const preview =
      message.length > 120 ? `${message.slice(0, 117)}...` : message;

    const recipient =
      senderRole === "PATIENT"
        ? await prisma.user.findFirst({
            where: { role: "DOCTOR" },
            select: { id: true, fcmToken: true },
          })
        : await prisma.user.findUnique({
            where: { id: patientId },
            select: { id: true, fcmToken: true },
          });

    if (!recipient?.fcmToken || recipient.id === senderId) {
      return;
    }

    await sendPushNotification({
      token: recipient.fcmToken,
      title: senderName || FcmTitles.NEW_CHAT_MESSAGE,
      body: preview,
      data: {
        type: "chat_message",
        appointmentId,
        patientId,
      },
    });
  },
};
