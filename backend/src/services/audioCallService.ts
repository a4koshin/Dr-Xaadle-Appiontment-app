import prisma from "../config/prisma";
import { assertAvCallAllowed } from "../lib/avCallWindow";
import { callSystemMessageText, normalizeCallType } from "../lib/callCopy";
import { getIceServers } from "../lib/iceServers";
import { chatService } from "./chatService";

export const ACTIVE_CALL_STATUSES = [
  "ringing",
  "connecting",
  "connected",
] as const;

export type CallRecord = {
  id: string;
  callerId: string;
  receiverId: string;
  appointmentId: string;
  type: string;
  status: string;
  startedAt: Date;
  answeredAt: Date | null;
  endedAt: Date | null;
  duration: number | null;
  createdAt: Date;
  updatedAt: Date;
};

export type SerializedCall = {
  callId: string;
  callerId: string;
  receiverId: string;
  appointmentId: string;
  type: string;
  status: string;
  startedAt: string;
  answeredAt: string | null;
  endedAt: string | null;
  duration: number | null;
  createdAt: string;
  updatedAt: string;
  direction?: "incoming" | "outgoing";
  peerName?: string | null;
  peerAvatarUrl?: string | null;
  callerName?: string | null;
  receiverName?: string | null;
  callerAvatarUrl?: string | null;
  receiverAvatarUrl?: string | null;
};

function serializeCall(
  call: CallRecord,
  options: {
    currentUserId?: string;
    peerName?: string | null;
    peerAvatarUrl?: string | null;
  } = {},
): SerializedCall {
  const direction =
    options.currentUserId == null
      ? undefined
      : call.callerId === options.currentUserId
        ? "outgoing"
        : "incoming";
  return {
    callId: call.id,
    callerId: call.callerId,
    receiverId: call.receiverId,
    appointmentId: call.appointmentId,
    type: call.type,
    status: call.status,
    startedAt: call.startedAt.toISOString(),
    answeredAt: call.answeredAt?.toISOString() ?? null,
    endedAt: call.endedAt?.toISOString() ?? null,
    duration: call.duration,
    createdAt: call.createdAt.toISOString(),
    updatedAt: call.updatedAt.toISOString(),
    direction,
    peerName: options.peerName ?? null,
    peerAvatarUrl: options.peerAvatarUrl ?? null,
    callerName: null,
    receiverName: null,
    callerAvatarUrl: null,
    receiverAvatarUrl: null,
  };
}

export function callEnvelope(
  call: Pick<
    CallRecord,
    "id" | "callerId" | "receiverId" | "appointmentId" | "status" | "type"
  >,
  extra: Record<string, unknown> = {},
) {
  return {
    callId: call.id,
    callerId: call.callerId,
    receiverId: call.receiverId,
    appointmentId: call.appointmentId,
    status: call.status,
    type: call.type,
    ...extra,
  };
}

export const audioCallService = {
  getIceServers,

  serializeCall,

  callEnvelope,

  isParticipant(call: Pick<CallRecord, "callerId" | "receiverId">, userId: string) {
    return call.callerId === userId || call.receiverId === userId;
  },

  otherPartyId(call: Pick<CallRecord, "callerId" | "receiverId">, userId: string) {
    return call.callerId === userId ? call.receiverId : call.callerId;
  },

  async findActiveCallForUser(userId: string) {
    return prisma.call.findFirst({
      where: {
        endedAt: null,
        status: { in: [...ACTIVE_CALL_STATUSES] },
        OR: [{ callerId: userId }, { receiverId: userId }],
      },
      orderBy: { createdAt: "desc" },
    });
  },

  async getCall(callId: string) {
    return prisma.call.findUnique({ where: { id: callId } });
  },

  async assertCallParticipant(callId: string, userId: string) {
    const call = await audioCallService.getCall(callId);
    if (!call) {
      throw new Error("Call not found.");
    }
    if (!audioCallService.isParticipant(call, userId)) {
      throw new Error("Access denied.");
    }
    return call;
  },

  async initiate(
    appointmentId: string,
    callerId: string,
    role: string,
    type: unknown = "audio",
  ): Promise<{ call: SerializedCall; busy: boolean }> {
    const callType = normalizeCallType(type);
    const appointment = await chatService.assertChatAccess(
      appointmentId,
      callerId,
      role,
    );
    assertAvCallAllowed(appointment);

    const receiverId =
      role === "PATIENT"
        ? await chatService.findDoctorUserId()
        : appointment.patientId;

    if (receiverId === callerId) {
      throw new Error("Cannot call yourself.");
    }

    const callerBusy = await audioCallService.findActiveCallForUser(callerId);
    if (callerBusy) {
      throw new Error("You are already in a call.");
    }

    const receiverBusy =
      await audioCallService.findActiveCallForUser(receiverId);
    if (receiverBusy) {
      const busyCall = await prisma.call.create({
        data: {
          callerId,
          receiverId,
          appointmentId,
          type: callType,
          status: "busy",
          startedAt: new Date(),
          endedAt: new Date(),
          duration: 0,
        },
      });
      return { call: serializeCall(busyCall), busy: true };
    }

    const call = await prisma.call.create({
      data: {
        callerId,
        receiverId,
        appointmentId,
        type: callType,
        status: "ringing",
      },
    });

    const people = await prisma.user.findMany({
      where: { id: { in: [callerId, receiverId] } },
      select: { id: true, fullName: true, avatarUrl: true },
    });
    const byId = Object.fromEntries(people.map((user) => [user.id, user]));

    return {
      call: {
        ...serializeCall(call),
        callerName: byId[callerId]?.fullName ?? null,
        receiverName: byId[receiverId]?.fullName ?? null,
        callerAvatarUrl: byId[callerId]?.avatarUrl ?? null,
        receiverAvatarUrl: byId[receiverId]?.avatarUrl ?? null,
      },
      busy: false,
    };
  },

  async markConnecting(callId: string, userId: string) {
    const call = await audioCallService.assertCallParticipant(callId, userId);
    if (call.status !== "ringing" && call.status !== "connecting") {
      throw new Error("Call is no longer ringing.");
    }
    if (call.receiverId !== userId) {
      throw new Error("Only the receiver can accept this call.");
    }
    return prisma.call.update({
      where: { id: callId },
      data: { status: "connecting" },
    });
  },

  async markConnected(callId: string, userId: string) {
    const call = await audioCallService.assertCallParticipant(callId, userId);
    if (call.endedAt) {
      throw new Error("Call already ended.");
    }
    if (call.status === "connected" && call.answeredAt) {
      return call;
    }
    return prisma.call.update({
      where: { id: callId },
      data: {
        status: "connected",
        answeredAt: call.answeredAt ?? new Date(),
      },
    });
  },

  async endCall(
    callId: string,
    userId: string,
    status:
      | "ended"
      | "declined"
      | "missed"
      | "failed"
      | "busy"
      | "cancelled" = "ended",
  ) {
    const call = await audioCallService.assertCallParticipant(callId, userId);
    if (call.endedAt) {
      return { call, systemMessage: null as null };
    }

    const endedAt = new Date();
    const persistedStatus =
      status === "cancelled" ? "missed" : status;
    const duration =
      call.answeredAt != null
        ? Math.max(
            0,
            Math.floor((endedAt.getTime() - call.answeredAt.getTime()) / 1000),
          )
        : persistedStatus === "ended"
          ? 0
          : null;

    const updated = await prisma.call.update({
      where: { id: callId },
      data: {
        status: persistedStatus,
        endedAt,
        duration,
      },
    });

    const systemMessage = await chatService.createCallSystemMessage({
      appointmentId: updated.appointmentId,
      senderId: updated.callerId,
      receiverId: updated.receiverId,
      text: callSystemMessageText(
        updated.status,
        updated.duration,
        updated.type,
      ),
      isRead: persistedStatus === "ended",
    });

    return { call: updated, systemMessage };
  },

  async listHistory(userId: string) {
    const rows = await prisma.call.findMany({
      where: {
        OR: [{ callerId: userId }, { receiverId: userId }],
      },
      orderBy: { createdAt: "desc" },
      take: 50,
      include: {
        caller: { select: { fullName: true, avatarUrl: true } },
        receiver: { select: { fullName: true, avatarUrl: true } },
      },
    });

    return rows.map((row) => {
      const peer = row.callerId === userId ? row.receiver : row.caller;
      return serializeCall(row, {
        currentUserId: userId,
        peerName: peer.fullName,
        peerAvatarUrl: peer.avatarUrl,
      });
    });
  },
};
