import { Namespace, Server, Socket } from "socket.io";
import { authenticateSocketToken, tokenFromHandshake } from "../lib/socketAuth";
import { getIceServers } from "../lib/iceServers";
import { RING_TIMEOUT_MS } from "../lib/fcm";
import {
  audioCallService,
  callEnvelope,
} from "../services/audioCallService";
import { callNotificationService } from "../services/callNotificationService";
import { chatService } from "../services/chatService";

const ringTimeouts = new Map<string, ReturnType<typeof setTimeout>>();

let audioCallIo: Server | null = null;
let audioCallNs: Namespace | null = null;

export function resetAudioCallTimeoutsForTests() {
  for (const timeout of ringTimeouts.values()) {
    clearTimeout(timeout);
  }
  ringTimeouts.clear();
}

function clearRingTimeout(callId: string) {
  const timeout = ringTimeouts.get(callId);
  if (timeout) {
    clearTimeout(timeout);
    ringTimeouts.delete(callId);
  }
}

function requireCallNamespace() {
  if (!audioCallIo || !audioCallNs) {
    throw new Error("Call socket is not ready.");
  }
  return { io: audioCallIo, callNs: audioCallNs };
}

async function finishCall(
  callId: string,
  actorId: string,
  status:
    | "ended"
    | "declined"
    | "missed"
    | "failed"
    | "busy"
    | "cancelled",
) {
  const { io, callNs } = requireCallNamespace();
  clearRingTimeout(callId);
  const result = await audioCallService.endCall(callId, actorId, status);
  const payload = callEnvelope(result.call);
  emitToUser(callNs, result.call.callerId, "call:end", payload);
  emitToUser(callNs, result.call.receiverId, "call:end", payload);
  if (result.systemMessage) {
    emitChatSystemMessage(io, result.systemMessage);
  }
  void callNotificationService
    .notifyEnded(result.call.receiverId, result.call.id, result.call.status)
    .catch((error) => {
      console.error("[AudioCall] incoming call ended FCM failed:", error);
    });
  return result.call;
}

export async function respondToIncomingCall(
  callId: string,
  userId: string,
  status: "declined" | "busy",
) {
  const { callNs } = requireCallNamespace();
  const call = await audioCallService.assertCallParticipant(callId, userId);
  if (call.receiverId !== userId) {
    throw new Error("Only the receiver can respond to this call.");
  }
  if (call.endedAt) {
    return call;
  }
  const ended = await finishCall(callId, userId, status);
  emitToUser(
    callNs,
    ended.callerId,
    status === "busy" ? "call:busy" : "call:reject",
    callEnvelope(ended),
  );
  return ended;
}

function requiredIds(payload: {
  callId?: string;
  callerId?: string;
  receiverId?: string;
}) {
  return Boolean(payload.callId);
}

function emitToUser(
  namespace: Namespace,
  userId: string,
  event: string,
  payload: unknown,
) {
  namespace.to(chatService.userRoom(userId)).emit(event, payload);
}

function emitChatSystemMessage(
  io: Server,
  message: {
    conversationId: string;
    senderId: string;
    receiverId: string;
  } & Record<string, unknown>,
) {
  io.of("/chat")
    .to(chatService.conversationRoom(message.conversationId))
    .to(chatService.userRoom(message.senderId))
    .to(chatService.userRoom(message.receiverId))
    .emit("new-message", message);
}

export const initAudioCallSocket = (io: Server): void => {
  const callNs = io.of("/call");
  audioCallIo = io;
  audioCallNs = callNs;

  callNs.use(async (socket, next) => {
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

  callNs.on("connection", (socket: Socket) => {
    const userId = socket.data.userId as string;
    const role = socket.data.role as string;
    socket.join(chatService.userRoom(userId));

    const startRingTimeout = (callId: string, actorId: string) => {
      clearRingTimeout(callId);
      ringTimeouts.set(
        callId,
        setTimeout(() => {
          ringTimeouts.delete(callId);
          void finishCall(callId, actorId, "missed").catch((error) => {
            console.error("[AudioCall] ring timeout failed:", error);
          });
        }, RING_TIMEOUT_MS),
      );
    };

    socket.on(
      "call:initiate",
      async (payload: { appointmentId?: string; type?: string }) => {
      if (!payload?.appointmentId) {
        socket.emit("call:end", {
          message: "Appointment is required.",
        });
        return;
      }

      try {
        const { call, busy } = await audioCallService.initiate(
          payload.appointmentId,
          userId,
          role,
          payload.type,
        );
        const iceServers = getIceServers();
        const envelope = {
          ...call,
          iceServers,
        };

        if (busy) {
          socket.emit("call:busy", envelope);
          emitToUser(callNs, call.callerId, "call:busy", envelope);
          return;
        }

        socket.data.activeCallId = call.callId;
          emitToUser(callNs, call.receiverId, "call:ring", envelope);
        socket.emit("call:ring", envelope);
        console.info(`[WEBRTC] callId=${call.callId} ring forwarded`);
        startRingTimeout(call.callId, userId);
        void callNotificationService
          .notifyIncoming({
            callId: call.callId,
            callerId: call.callerId,
            receiverId: call.receiverId,
            appointmentId: call.appointmentId,
            callerName: call.callerName || call.peerName || "Dr Xaadle",
            callType: call.type === "video" ? "video" : "audio",
          })
          .catch((error) => {
            console.error("[AudioCall] incoming call FCM failed:", error);
          });
      } catch (error: unknown) {
        const message =
          error instanceof Error ? error.message : "Could not start call.";
        socket.emit("call:end", {
          appointmentId: payload.appointmentId,
          status: "failed",
          message,
        });
      }
    });

    socket.on(
      "call:accept",
      async (payload: {
        callId?: string;
        callerId?: string;
        receiverId?: string;
      }) => {
        if (!requiredIds(payload)) {
          return;
        }
        try {
          const call = await audioCallService.markConnecting(
            payload.callId!,
            userId,
          );
          clearRingTimeout(call.id);
          socket.data.activeCallId = call.id;
          const envelope = callEnvelope(call, {
            iceServers: getIceServers(),
          });
          emitToUser(callNs, call.callerId, "call:accept", envelope);
          socket.emit("call:accept", envelope);
          console.info(`[WEBRTC] callId=${call.id} accept forwarded`);
        } catch (error: unknown) {
          const message =
            error instanceof Error ? error.message : "Could not accept call.";
          socket.emit("call:end", {
            ...payload,
            status: "failed",
            message,
          });
        }
      },
    );

    socket.on(
      "call:reject",
      async (payload: {
        callId?: string;
        callerId?: string;
        receiverId?: string;
      }) => {
        if (!requiredIds(payload)) {
          return;
        }
        try {
          const call = await audioCallService.assertCallParticipant(
            payload.callId!,
            userId,
          );
          if (call.receiverId !== userId) {
            throw new Error("Access denied.");
          }
          const ended = await finishCall(call.id, userId, "declined");
          emitToUser(
            callNs,
            ended.callerId,
            "call:reject",
            callEnvelope(ended),
          );
        } catch (error: unknown) {
          const message =
            error instanceof Error ? error.message : "Could not reject call.";
          socket.emit("call:end", { ...payload, status: "failed", message });
        }
      },
    );

    socket.on(
      "call:busy",
      async (payload: {
        callId?: string;
        callerId?: string;
        receiverId?: string;
      }) => {
        if (!payload?.callId) {
          return;
        }
        try {
          await audioCallService.assertCallParticipant(payload.callId, userId);
          await finishCall(payload.callId, userId, "busy");
        } catch (error: unknown) {
          const message =
            error instanceof Error ? error.message : "Could not mark busy.";
          socket.emit("call:end", { ...payload, status: "failed", message });
        }
      },
    );

    socket.on(
      "call:cancel",
      async (payload: {
        callId?: string;
        callerId?: string;
        receiverId?: string;
      }) => {
        if (!requiredIds(payload)) {
          return;
        }
        try {
          const call = await audioCallService.assertCallParticipant(
            payload.callId!,
            userId,
          );
          if (call.callerId !== userId) {
            throw new Error("Access denied.");
          }
          const ended = await finishCall(call.id, userId, "cancelled");
          emitToUser(
            callNs,
            ended.receiverId,
            "call:cancel",
            callEnvelope(ended),
          );
        } catch (error: unknown) {
          const message =
            error instanceof Error ? error.message : "Could not cancel call.";
          socket.emit("call:end", { ...payload, status: "failed", message });
        }
      },
    );

    socket.on(
      "call:offer",
      async (payload: {
        callId?: string;
        callerId?: string;
        receiverId?: string;
        sdp?: string;
      }) => {
        if (!requiredIds(payload) || !payload.sdp) {
          return;
        }
        try {
          const call = await audioCallService.assertCallParticipant(
            payload.callId!,
            userId,
          );
          if (call.callerId !== userId) {
            throw new Error("Only the caller can send the offer.");
          }
          emitToUser(
            callNs,
            call.receiverId,
            "call:offer",
            callEnvelope(call, { sdp: payload.sdp }),
          );
          console.info(
            `[WEBRTC] callId=${call.id} offer forwarded sdpChars=${payload.sdp.length}`,
          );
        } catch (error: unknown) {
          const message =
            error instanceof Error ? error.message : "Access denied.";
          socket.emit("call:end", { ...payload, status: "failed", message });
        }
      },
    );

    socket.on(
      "call:answer",
      async (payload: {
        callId?: string;
        callerId?: string;
        receiverId?: string;
        sdp?: string;
      }) => {
        if (!requiredIds(payload) || !payload.sdp) {
          return;
        }
        try {
          const call = await audioCallService.assertCallParticipant(
            payload.callId!,
            userId,
          );
          if (call.receiverId !== userId) {
            throw new Error("Only the receiver can send the answer.");
          }
          emitToUser(
            callNs,
            call.callerId,
            "call:answer",
            callEnvelope(call, { sdp: payload.sdp }),
          );
          console.info(
            `[WEBRTC] callId=${call.id} answer forwarded sdpChars=${payload.sdp.length}`,
          );
        } catch (error: unknown) {
          const message =
            error instanceof Error ? error.message : "Access denied.";
          socket.emit("call:end", { ...payload, status: "failed", message });
        }
      },
    );

    socket.on(
      "call:ice-candidate",
      async (payload: {
        callId?: string;
        callerId?: string;
        receiverId?: string;
        candidate?: unknown;
      }) => {
        if (!requiredIds(payload) || payload.candidate == null) {
          return;
        }
        try {
          const call = await audioCallService.assertCallParticipant(
            payload.callId!,
            userId,
          );
          emitToUser(
            callNs,
            audioCallService.otherPartyId(call, userId),
            "call:ice-candidate",
            callEnvelope(call, { candidate: payload.candidate }),
          );
          console.info(`[WEBRTC] callId=${call.id} ICE candidate forwarded`);
        } catch (error) {
          const message =
            error instanceof Error ? error.message : "Access denied.";
          console.info(
            `[WEBRTC] ICE candidate not forwarded callId=${payload.callId} reason=${message}`,
          );
        }
      },
    );

    socket.on(
      "call:connected",
      async (payload: {
        callId?: string;
        callerId?: string;
        receiverId?: string;
      }) => {
        if (!requiredIds(payload)) {
          return;
        }
        try {
          const call = await audioCallService.markConnected(
            payload.callId!,
            userId,
          );
          clearRingTimeout(call.id);
          const envelope = callEnvelope(call);
          emitToUser(callNs, call.callerId, "call:connected", envelope);
          emitToUser(callNs, call.receiverId, "call:connected", envelope);
        } catch (error: unknown) {
          const message =
            error instanceof Error ? error.message : "Could not connect call.";
          socket.emit("call:end", { ...payload, status: "failed", message });
        }
      },
    );

    socket.on(
      "call:end",
      async (payload: {
        callId?: string;
        callerId?: string;
        receiverId?: string;
      }) => {
        if (!requiredIds(payload)) {
          return;
        }
        try {
          const existing = await audioCallService.assertCallParticipant(
            payload.callId!,
            userId,
          );
          const status = existing.answeredAt ? "ended" : "missed";
          await finishCall(payload.callId!, userId, status);
        } catch (error: unknown) {
          const message =
            error instanceof Error ? error.message : "Could not end call.";
          socket.emit("call:end", { ...payload, status: "failed", message });
        }
      },
    );

    socket.on("disconnect", () => {
      const activeCallId = socket.data.activeCallId as string | undefined;
      if (!activeCallId) {
        return;
      }
      void (async () => {
        const call = await audioCallService.getCall(activeCallId);
        if (!call || call.endedAt) {
          return;
        }
        if (call.status === "ringing" && call.callerId === userId) {
          await finishCall(call.id, userId, "cancelled");
        }
      })().catch((error) => {
        console.error("[AudioCall] disconnect cleanup failed:", error);
      });
    });
  });
};
