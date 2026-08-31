import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

const initiate = vi.fn();
const markConnecting = vi.fn();
const markConnected = vi.fn();
const endCall = vi.fn();
const assertCallParticipant = vi.fn();
const getCall = vi.fn();
const authenticateSocketToken = vi.fn();

vi.mock("../services/audioCallService", async () => {
  const actual = await vi.importActual<
    typeof import("../services/audioCallService")
  >("../services/audioCallService");
  return {
    ...actual,
    audioCallService: {
      ...actual.audioCallService,
      initiate: (...args: unknown[]) => initiate(...args),
      markConnecting: (...args: unknown[]) => markConnecting(...args),
      markConnected: (...args: unknown[]) => markConnected(...args),
      endCall: (...args: unknown[]) => endCall(...args),
      assertCallParticipant: (...args: unknown[]) =>
        assertCallParticipant(...args),
      getCall: (...args: unknown[]) => getCall(...args),
    },
  };
});

vi.mock("../services/chatService", () => ({
  chatService: {
    userRoom: (id: string) => `user:${id}`,
    conversationRoom: (id: string) => `conversation:${id}`,
  },
}));

vi.mock("../lib/socketAuth", async () => {
  const actual = await vi.importActual<typeof import("../lib/socketAuth")>(
    "../lib/socketAuth",
  );
  return {
    ...actual,
    authenticateSocketToken: (...args: unknown[]) =>
      authenticateSocketToken(...args),
  };
});

vi.mock("../services/callNotificationService", () => ({
  callNotificationService: {
    notifyIncoming: vi.fn().mockResolvedValue({ sent: 0 }),
    notifyEnded: vi.fn().mockResolvedValue({ sent: 0 }),
  },
}));

import {
  initAudioCallSocket,
  resetAudioCallTimeoutsForTests,
} from "./audioCallHandler";
import { callNotificationService } from "../services/callNotificationService";

type Emitted = {
  rooms: string[];
  event: string;
  payload: unknown;
};

function createNamespace() {
  const connectionListeners: Array<(socket: FakeSocket) => void> = [];
  const emitted: Emitted[] = [];
  const namespaces = new Map<string, ReturnType<typeof createNamespace>>();

  const operator = (rooms: string[]) => ({
    to(next: string) {
      return operator([...rooms, next]);
    },
    emit(event: string, payload: unknown) {
      emitted.push({ rooms, event, payload });
    },
  });

  const ns = {
    use: vi.fn(),
    on(event: string, handler: (socket: FakeSocket) => void) {
      if (event === "connection") {
        connectionListeners.push(handler);
      }
    },
    to(room: string) {
      return operator([room]);
    },
    emit(event: string, payload: unknown) {
      emitted.push({ rooms: [], event, payload });
    },
    emitted,
    connectionListeners,
    namespaces,
  };
  return ns;
}

type FakeSocket = {
  id: string;
  data: Record<string, unknown>;
  join: ReturnType<typeof vi.fn>;
  emit: ReturnType<typeof vi.fn>;
  handlers: Record<string, (payload: unknown) => unknown>;
  on: (event: string, handler: (payload: unknown) => unknown) => void;
};

function createSocket(userId: string, role: string): FakeSocket {
  const handlers: Record<string, (payload: unknown) => unknown> = {};
  return {
    id: `socket-${userId}`,
    data: { userId, role },
    join: vi.fn(),
    emit: vi.fn(),
    handlers,
    on(event, handler) {
      handlers[event] = handler;
    },
  };
}

const ringing = {
  callId: "call-1",
  id: "call-1",
  callerId: "doctor-1",
  receiverId: "patient-1",
  appointmentId: "appt-1",
  type: "audio",
  status: "ringing",
};

describe("initAudioCallSocket", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.useFakeTimers();
    resetAudioCallTimeoutsForTests();
    endCall.mockImplementation(async (callId: string, _userId: string, status: string) => ({
      call: {
        ...ringing,
        id: callId,
        status: status === "cancelled" ? "missed" : status,
        answeredAt: null,
      },
      systemMessage: {
        conversationId: "patient-1",
        senderId: "doctor-1",
        receiverId: "patient-1",
        message: "Missed audio call",
        messageType: "call",
      },
    }));
  });

  afterEach(() => {
    resetAudioCallTimeoutsForTests();
    vi.useRealTimers();
  });

  function boot(userId = "doctor-1", role = "DOCTOR") {
    const callNs = createNamespace();
    const chatNs = createNamespace();
    const io = {
      of(name: string) {
        if (name === "/call") {
          return callNs;
        }
        if (name === "/chat") {
          return chatNs;
        }
        return callNs;
      },
    };
    initAudioCallSocket(io as never);
    const socket = createSocket(userId, role);
    callNs.connectionListeners[0](socket);
    return { callNs, chatNs, socket };
  }

  it("rings the receiver with callId, callerId and receiverId", async () => {
    const { callNs, socket } = boot();
    initiate.mockResolvedValue({ call: ringing, busy: false });

    await socket.handlers["call:initiate"]({ appointmentId: "appt-1" });

    expect(initiate).toHaveBeenCalledWith(
      "appt-1",
      "doctor-1",
      "DOCTOR",
      undefined,
    );
    expect(callNs.emitted).toContainEqual({
      rooms: ["user:patient-1"],
      event: "call:ring",
      payload: expect.objectContaining({
        callId: "call-1",
        callerId: "doctor-1",
        receiverId: "patient-1",
      }),
    });
    expect(callNotificationService.notifyIncoming).toHaveBeenCalledWith(
      expect.objectContaining({
        callId: "call-1",
        callerId: "doctor-1",
        receiverId: "patient-1",
        callType: "audio",
        callerName: "Dr Xaadle",
      }),
    );
  });

  it("emits call:busy when the receiver is already on a call", async () => {
    const { socket } = boot();
    initiate.mockResolvedValue({
      call: { ...ringing, status: "busy" },
      busy: true,
    });

    await socket.handlers["call:initiate"]({ appointmentId: "appt-1" });

    expect(socket.emit).toHaveBeenCalledWith(
      "call:busy",
      expect.objectContaining({ callId: "call-1", status: "busy" }),
    );
  });

  it("does not start a call when access is denied", async () => {
    const { callNs, socket } = boot("other-patient", "PATIENT");
    initiate.mockRejectedValue(new Error("Access denied."));

    await socket.handlers["call:initiate"]({ appointmentId: "appt-1" });

    expect(
      callNs.emitted.filter((item) => item.event === "call:ring"),
    ).toEqual([]);
    expect(socket.emit).toHaveBeenCalledWith(
      "call:end",
      expect.objectContaining({ message: "Access denied.", status: "failed" }),
    );
  });

  it("only the receiver can accept", async () => {
    const { socket } = boot("doctor-1", "DOCTOR");
    markConnecting.mockRejectedValue(
      new Error("Only the receiver can accept this call."),
    );

    await socket.handlers["call:accept"]({
      callId: "call-1",
      callerId: "doctor-1",
      receiverId: "patient-1",
    });

    expect(socket.emit).toHaveBeenCalledWith(
      "call:end",
      expect.objectContaining({
        message: "Only the receiver can accept this call.",
      }),
    );
  });

  it("forwards accept to the caller", async () => {
    const { callNs, socket } = boot("patient-1", "PATIENT");
    markConnecting.mockResolvedValue({
      ...ringing,
      status: "connecting",
    });

    await socket.handlers["call:accept"]({
      callId: "call-1",
      callerId: "doctor-1",
      receiverId: "patient-1",
    });

    expect(callNs.emitted).toContainEqual({
      rooms: ["user:doctor-1"],
      event: "call:accept",
      payload: expect.objectContaining({
        callId: "call-1",
        callerId: "doctor-1",
        receiverId: "patient-1",
      }),
    });
  });

  it("does not forward an offer from a user who is not the caller", async () => {
    const { callNs, socket } = boot("patient-1", "PATIENT");
    assertCallParticipant.mockResolvedValue(ringing);

    await socket.handlers["call:offer"]({
      callId: "call-1",
      callerId: "doctor-1",
      receiverId: "patient-1",
      sdp: "offer-sdp",
    });

    expect(
      callNs.emitted.filter((item) => item.event === "call:offer"),
    ).toEqual([]);
  });

  it("forwards ICE to the other party after access is verified", async () => {
    const { callNs, socket } = boot("doctor-1", "DOCTOR");
    assertCallParticipant.mockResolvedValue(ringing);

    await socket.handlers["call:ice-candidate"]({
      callId: "call-1",
      callerId: "doctor-1",
      receiverId: "patient-1",
      candidate: { candidate: "candidate:1" },
    });

    expect(callNs.emitted).toContainEqual({
      rooms: ["user:patient-1"],
      event: "call:ice-candidate",
      payload: expect.objectContaining({
        callId: "call-1",
        candidate: { candidate: "candidate:1" },
      }),
    });
  });

  it("marks a ringing call missed after the ring timeout", async () => {
    const { callNs, socket } = boot();
    initiate.mockResolvedValue({ call: ringing, busy: false });
    await socket.handlers["call:initiate"]({ appointmentId: "appt-1" });

    await vi.advanceTimersByTimeAsync(30_000);

    expect(endCall).toHaveBeenCalledWith("call-1", "doctor-1", "missed");
    expect(callNs.emitted.some((item) => item.event === "call:end")).toBe(true);
  });

  it("cancels a ringing call when the caller disconnects", async () => {
    const { socket } = boot();
    socket.data.activeCallId = "call-1";
    getCall.mockResolvedValue(ringing);

    await socket.handlers.disconnect({});
    await Promise.resolve();
    await Promise.resolve();

    expect(endCall).toHaveBeenCalledWith("call-1", "doctor-1", "cancelled");
  });

  it("forwards video type on initiate", async () => {
    const { callNs, socket } = boot();
    initiate.mockResolvedValue({
      call: { ...ringing, type: "video" },
      busy: false,
    });

    await socket.handlers["call:initiate"]({
      appointmentId: "appt-1",
      type: "video",
    });

    expect(initiate).toHaveBeenCalledWith(
      "appt-1",
      "doctor-1",
      "DOCTOR",
      "video",
    );
    expect(callNs.emitted).toContainEqual({
      rooms: ["user:patient-1"],
      event: "call:ring",
      payload: expect.objectContaining({ type: "video" }),
    });
  });
});
