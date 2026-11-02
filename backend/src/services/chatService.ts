import prisma from "../config/prisma";
import type { Appointment, ChatMessage } from "../generated/prisma/client";
import { AppointmentStatus } from "../generated/prisma/enums";
import { userRoom } from "../socket/roomUtils";
import { presenceService } from "./presenceService";

/** Free messaging — not gated on doctor approval. Block only ended visits. */
const CHAT_BLOCKED_STATUSES: AppointmentStatus[] = [
  AppointmentStatus.DECLINED,
  AppointmentStatus.CANCELLED,
  AppointmentStatus.EXPIRED,
];

const CHAT_LIST_STATUSES: AppointmentStatus[] = [
  AppointmentStatus.PENDING_PAYMENT,
  AppointmentStatus.PENDING,
  AppointmentStatus.APPROVED,
  AppointmentStatus.COMPLETED,
];

export type ChatDeliveryStatus = "sent" | "delivered" | "read";

type ConversationAppointment = Appointment & {
  patient: { id: string; fullName: string; avatarUrl: string | null };
  chatMessages: ChatMessage[];
};

type SerializedChatMessage = {
  id: string;
  appointmentId: string;
  conversationId: string;
  patientId: string;
  senderId: string;
  receiverId: string;
  senderName: string | null;
  message: string;
  messageType: string;
  createdAt: string;
  updatedAt: string;
  isRead: boolean;
  readAt: string | null;
  deliveredAt: string | null;
  clientMessageId: string | null;
  deliveryStatus: ChatDeliveryStatus;
};

export function deriveDeliveryStatus(message: {
  isRead: boolean;
  deliveredAt: Date | null;
}): ChatDeliveryStatus {
  if (message.isRead) {
    return "read";
  }
  if (message.deliveredAt) {
    return "delivered";
  }
  return "sent";
}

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

  if (role !== "PATIENT" && role !== "DOCTOR") {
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

async function findDoctorUserId() {
  const doctor = await prisma.user.findFirst({
    where: { role: "DOCTOR" },
    select: { id: true },
  });
  if (!doctor) {
    throw new Error("Doctor account was not found.");
  }
  return doctor.id;
}

function serializeMessage(
  message: {
    id: string;
    appointmentId: string;
    conversationId: string;
    senderId: string;
    receiverId: string;
    message: string;
    messageType: string;
    createdAt: Date;
    updatedAt: Date;
    isRead: boolean;
    readAt: Date | null;
    deliveredAt: Date | null;
    clientMessageId: string | null;
  },
  patientId: string,
  senderName?: string | null,
): SerializedChatMessage {
  return {
    id: message.id,
    appointmentId: message.appointmentId,
    conversationId: message.conversationId,
    patientId,
    senderId: message.senderId,
    receiverId: message.receiverId,
    senderName: senderName ?? null,
    message: message.message,
    messageType: message.messageType,
    createdAt: message.createdAt.toISOString(),
    updatedAt: message.updatedAt.toISOString(),
    isRead: message.isRead,
    readAt: message.readAt?.toISOString() ?? null,
    deliveredAt: message.deliveredAt?.toISOString() ?? null,
    clientMessageId: message.clientMessageId,
    deliveryStatus: deriveDeliveryStatus(message),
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

  userRoom,

  findDoctorUserId,

  conversationRoom: (conversationId: string) =>
    `conversation:${conversationId}`,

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

    const byPatient = new Map<string, ConversationAppointment[]>();
    for (const appointment of appointments) {
      const list = byPatient.get(appointment.patientId) ?? [];
      list.push(appointment);
      byPatient.set(appointment.patientId, list);
    }

    const unreadRows =
      appointments.length === 0
        ? []
        : await prisma.chatMessage.groupBy({
            by: ["conversationId"],
            where: {
              receiverId: userId,
              isRead: false,
              appointmentId: { in: appointments.map((item) => item.id) },
            },
            _count: { _all: true },
          });
    const unreadByConversation = new Map(
      unreadRows.map((row) => [row.conversationId, row._count._all]),
    );

    let doctorId: string | null = null;
    if (role === "PATIENT") {
      try {
        doctorId = await findDoctorUserId();
      } catch {
        doctorId = null;
      }
    }

    const peerIds = [
      ...new Set(
        [...byPatient.keys(), ...(doctorId ? [doctorId] : [])].filter(
          (id) => id !== userId,
        ),
      ),
    ];
    const lastSeenRows =
      peerIds.length === 0
        ? []
        : await prisma.user.findMany({
            where: { id: { in: peerIds } },
            select: { id: true, lastSeen: true },
          });
    const lastSeenByUser = new Map(
      lastSeenRows.map((row) => [
        row.id,
        row.lastSeen?.toISOString() ?? null,
      ]),
    );

    const conversations = [...byPatient.entries()].map(
      ([, patientAppointments]) => {
        const primary = pickPrimaryAppointment(patientAppointments);
        const lastMessageAcross = patientAppointments
          .map((appointment) => appointment.chatMessages[0] ?? null)
          .filter((message): message is ChatMessage => message != null)
          .sort(
            (a, b) => b.createdAt.getTime() - a.createdAt.getTime(),
          )[0];
        const peerUserId =
          role === "PATIENT" ? doctorId : primary.patientId;

        return {
          appointmentId: primary.id,
          conversationId: primary.patientId,
          scheduledAt: primary.scheduledAt.toISOString(),
          patientId: primary.patientId,
          patientName: primary.patient.fullName,
          patientAvatarUrl: primary.patient.avatarUrl,
          lastMessage: lastMessageAcross?.message ?? null,
          lastMessageAt: lastMessageAcross?.createdAt.toISOString() ?? null,
          unreadCount: unreadByConversation.get(primary.patientId) ?? 0,
          peerUserId,
          peerOnline: peerUserId
            ? presenceService.isOnline(peerUserId)
            : false,
          peerLastSeen: peerUserId
            ? (lastSeenByUser.get(peerUserId) ?? null)
            : null,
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
    options: { since?: string; limit?: number } = {},
  ) => {
    const appointment = await assertChatAccess(appointmentId, userId, role);
    const appointmentIds = await findChatEligibleAppointmentIds(
      appointment.patientId,
    );

    if (appointmentIds.length === 0) {
      return [];
    }

    const sinceDate = options.since ? new Date(options.since) : undefined;
    if (sinceDate && Number.isNaN(sinceDate.getTime())) {
      throw new Error("Invalid since timestamp.");
    }

    const messages = await prisma.chatMessage.findMany({
      where: {
        appointmentId: { in: appointmentIds },
        ...(sinceDate ? { createdAt: { gt: sinceDate } } : {}),
      },
      include: { sender: { select: { fullName: true } } },
      orderBy: { createdAt: "asc" },
      take: options.limit ?? 200,
    });

    return messages.map((message) =>
      serializeMessage(
        message,
        appointment.patientId,
        message.sender.fullName,
      ),
    );
  },

  createMessage: async (
    appointmentId: string,
    senderId: string,
    role: string,
    message: string,
    options: { clientMessageId?: string; messageType?: string } = {},
  ) => {
    const appointment = await assertChatAccess(appointmentId, senderId, role);

    const trimmed = message.trim();
    if (!trimmed) {
      throw new Error("Message cannot be empty.");
    }
    if (trimmed.length > 2000) {
      throw new Error("Message is too long.");
    }

    const messageType = options.messageType?.trim() || "text";
    if (messageType !== "text") {
      throw new Error("Unsupported message type.");
    }

    const clientMessageId = options.clientMessageId?.trim() || undefined;
    if (clientMessageId) {
      const existing = await prisma.chatMessage.findFirst({
        where: { senderId, clientMessageId },
        include: { sender: { select: { fullName: true } } },
      });
      if (existing) {
        return serializeMessage(
          existing,
          appointment.patientId,
          existing.sender.fullName,
        );
      }
    }

    const receiverId =
      role === "PATIENT" ? await findDoctorUserId() : appointment.patientId;

    if (receiverId === senderId) {
      throw new Error("Cannot send a message to yourself.");
    }

    try {
      const saved = await prisma.chatMessage.create({
        data: {
          appointmentId,
          conversationId: appointment.patientId,
          senderId,
          receiverId,
          message: trimmed,
          messageType,
          clientMessageId,
        },
        include: { sender: { select: { fullName: true } } },
      });

      return serializeMessage(
        saved,
        appointment.patientId,
        saved.sender.fullName,
      );
    } catch (error: unknown) {
      const code =
        typeof error === "object" && error && "code" in error
          ? (error as { code?: string }).code
          : undefined;
      if (code === "P2002" && clientMessageId) {
        const existing = await prisma.chatMessage.findFirst({
          where: { senderId, clientMessageId },
          include: { sender: { select: { fullName: true } } },
        });
        if (existing) {
          return serializeMessage(
            existing,
            appointment.patientId,
            existing.sender.fullName,
          );
        }
      }
      throw error;
    }
  },

  markDelivered: async (messageId: string, recipientId: string) => {
    const message = await prisma.chatMessage.findUnique({
      where: { id: messageId },
    });
    if (!message || message.receiverId !== recipientId) {
      return null;
    }
    if (message.deliveredAt) {
      const sender = await prisma.user.findUnique({
        where: { id: message.senderId },
        select: { fullName: true },
      });
      return serializeMessage(message, message.conversationId, sender?.fullName);
    }

    const updated = await prisma.chatMessage.update({
      where: { id: messageId },
      data: { deliveredAt: new Date() },
      include: { sender: { select: { fullName: true } } },
    });
    return serializeMessage(
      updated,
      updated.conversationId,
      updated.sender.fullName,
    );
  },

  markDeliveredMany: async (messageIds: string[], recipientId: string) => {
    const uniqueIds = [...new Set(messageIds.filter((id) => id.length > 0))];
    const delivered = [];
    for (const messageId of uniqueIds) {
      const saved = await chatService.markDelivered(messageId, recipientId);
      if (saved) {
        delivered.push(saved);
      }
    }
    return delivered;
  },

  markConversationRead: async (
    appointmentId: string,
    userId: string,
    role: string,
  ) => {
    const appointment = await assertChatAccess(appointmentId, userId, role);
    const appointmentIds = await findChatEligibleAppointmentIds(
      appointment.patientId,
    );

    const unread = await prisma.chatMessage.findMany({
      where: {
        appointmentId: { in: appointmentIds },
        receiverId: userId,
        isRead: false,
      },
      select: { id: true, senderId: true },
    });

    if (unread.length === 0) {
      return { messageIds: [] as string[], senderIds: [] as string[] };
    }

    const now = new Date();
    await prisma.chatMessage.updateMany({
      where: { id: { in: unread.map((item) => item.id) } },
      data: { isRead: true, readAt: now, deliveredAt: now },
    });

    return {
      messageIds: unread.map((item) => item.id),
      senderIds: [...new Set(unread.map((item) => item.senderId))],
    };
  },

  createCallSystemMessage: async ({
    appointmentId,
    senderId,
    receiverId,
    text,
    isRead,
  }: {
    appointmentId: string;
    senderId: string;
    receiverId: string;
    text: string;
    isRead: boolean;
  }) => {
    const appointment = await prisma.appointment.findUnique({
      where: { id: appointmentId },
      select: { patientId: true },
    });
    if (!appointment) {
      throw new Error("Appointment not found.");
    }

    const saved = await prisma.chatMessage.create({
      data: {
        appointmentId,
        conversationId: appointment.patientId,
        senderId,
        receiverId,
        message: text,
        messageType: "call",
        isRead,
        readAt: isRead ? new Date() : null,
      },
      include: { sender: { select: { fullName: true } } },
    });

    return serializeMessage(
      saved,
      appointment.patientId,
      saved.sender.fullName,
    );
  },
};
