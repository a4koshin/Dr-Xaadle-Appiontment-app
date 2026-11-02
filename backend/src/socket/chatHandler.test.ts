import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

const createMessage = vi.fn();
const assertChatAccess = vi.fn();
const markDelivered = vi.fn();
const markConversationRead = vi.fn();
const sendChatNotification = vi.fn().mockResolvedValue({ sent: 0 });
const authenticateSocketToken = vi.fn();

const markDeliveredMany = vi.fn();
const findDoctorUserId = vi.fn();
const presenceConnect = vi.fn();
const presenceDisconnect = vi.fn();
const presenceSnapshot = vi.fn();

vi.mock("../services/chatService", () => ({
  chatService: {
    userRoom: (id: string) => `user:${id}`,
    conversationRoom: (id: string) => `conversation:${id}`,
    assertChatAccess: (...args: unknown[]) => assertChatAccess(...args),
    createMessage: (...args: unknown[]) => createMessage(...args),
    markDelivered: (...args: unknown[]) => markDelivered(...args),
    markDeliveredMany: (...args: unknown[]) => markDeliveredMany(...args),
    markConversationRead: (...args: unknown[]) =>
      markConversationRead(...args),
    findDoctorUserId: (...args: unknown[]) => findDoctorUserId(...args),
  },
}));

vi.mock("../services/presenceService", () => ({
  presenceService: {
    presenceRoom: (id: string) => `presence:${id}`,
    connect: (...args: unknown[]) => presenceConnect(...args),
    disconnect: (...args: unknown[]) => presenceDisconnect(...args),
    snapshot: (...args: unknown[]) => presenceSnapshot(...args),
    isOnline: vi.fn(),
  },
}));

vi.mock("../services/chatNotificationService", () => ({
  chatNotificationService: {
    sendChatNotification: (...args: unknown[]) =>
      sendChatNotification(...args),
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

import { initChatSocket } from "./chatHandler";

type Emitted = {
  rooms: string[];
  event: string;
  payload: unknown;
  except?: string;
};

function createNamespace() {
  const connectionListeners: Array<(socket: FakeSocket) => void> = [];
  const emitted: Emitted[] = [];
  const fetchSockets = vi.fn().mockResolvedValue([]);

  const operator = (rooms: string[]) => ({
    to(next: string) {
      return operator([...rooms, next]);
    },
    except(id: string) {
      return {
        emit(event: string, payload: unknown) {
          emitted.push({ rooms, event, payload, except: id });
        },
      };
    },
    emit(event: string, payload: unknown) {
      emitted.push({ rooms, event, payload });
    },
  });

  return {
    use: vi.fn(),
    on(event: string, handler: (socket: FakeSocket) => void) {
      if (event === "connection") {
        connectionListeners.push(handler);
      }
    },
    to(room: string) {
      return operator([room]);
    },
    in() {
      return { fetchSockets };
    },
    emitted,
    fetchSockets,
    connectionListeners,
  };
}

type FakeSocket = {
  id: string;
  data: Record<string, unknown>;
  join: ReturnType<typeof vi.fn>;
  leave: ReturnType<typeof vi.fn>;
  emit: ReturnType<typeof vi.fn>;
  handlers: Record<string, (payload: unknown) => unknown>;
  on: (event: string, handler: (payload: unknown) => unknown) => void;
};

function createSocket(userId: string, role: string): FakeSocket {
  const handlers: Record<string, (payload: unknown) => unknown> = {};
  return {
    id: "socket-patient",
    data: { userId, role },
    join: vi.fn(),
    leave: vi.fn(),
    emit: vi.fn(),
    handlers,
    on(event, handler) {
      handlers[event] = handler;
    },
  };
}

const savedMessage = {
  id: "msg-1",
  appointmentId: "appt-1",
  conversationId: "patient-1",
  patientId: "patient-1",
  senderId: "patient-1",
  receiverId: "doctor-1",
  clientMessageId: "client-1",
  message: "Hello doctor",
  senderName: "Amina",
};

describe("initChatSocket send-message", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    markConversationRead.mockResolvedValue({
      messageIds: [],
      senderIds: [],
    });
    sendChatNotification.mockResolvedValue({ sent: 0, skipped: false });
    presenceConnect.mockResolvedValue({
      becameOnline: true,
      snapshot: { userId: "patient-1", online: true, lastSeen: null },
    });
    presenceDisconnect.mockResolvedValue({
      becameOffline: false,
      snapshot: { userId: "patient-1", online: true, lastSeen: null },
    });
    presenceSnapshot.mockResolvedValue({
      userId: "doctor-1",
      online: true,
      lastSeen: null,
    });
    findDoctorUserId.mockResolvedValue("doctor-1");
  });

  it("acks the sender and emits once to conversation + recipient rooms", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);

    const socket = createSocket("patient-1", "PATIENT");
    ns.connectionListeners[0](socket);

    createMessage.mockResolvedValue(savedMessage);
    ns.fetchSockets.mockResolvedValue([]);

    await socket.handlers["send-message"]({
      appointmentId: "appt-1",
      message: "Hello doctor",
      clientMessageId: "client-1",
    });

    expect(createMessage).toHaveBeenCalledWith(
      "appt-1",
      "patient-1",
      "PATIENT",
      "Hello doctor",
      { clientMessageId: "client-1", messageType: undefined },
    );
    expect(socket.emit).toHaveBeenCalledWith(
      "message-ack",
      expect.objectContaining({
        ok: true,
        clientMessageId: "client-1",
        message: savedMessage,
      }),
    );

    const newMessage = ns.emitted.find((item) => item.event === "new-message");
    expect(newMessage).toEqual({
      rooms: ["conversation:patient-1", "user:doctor-1"],
      event: "new-message",
      payload: savedMessage,
      except: "socket-patient",
    });
  });

  it("marks delivered and notifies the sender when the recipient is online", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("patient-1", "PATIENT");
    ns.connectionListeners[0](socket);

    createMessage.mockResolvedValue(savedMessage);
    ns.fetchSockets.mockResolvedValue([{ id: "socket-doctor" }]);
    markDelivered.mockResolvedValue({
      ...savedMessage,
      deliveredAt: "2026-08-31T10:00:01.000Z",
    });

    await socket.handlers["send-message"]({
      appointmentId: "appt-1",
      message: "Hello doctor",
      clientMessageId: "client-1",
    });

    expect(markDelivered).toHaveBeenCalledWith("msg-1", "doctor-1");
    expect(ns.emitted).toContainEqual({
      rooms: ["user:patient-1"],
      event: "message-delivered",
      payload: {
        messageId: "msg-1",
        clientMessageId: "client-1",
        deliveredAt: "2026-08-31T10:00:01.000Z",
      },
    });
  });

  it("skips FCM when the doctor is viewing the conversation", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("patient-1", "PATIENT");
    ns.connectionListeners[0](socket);

    createMessage.mockResolvedValue(savedMessage);
    ns.fetchSockets.mockResolvedValue([
      { id: "socket-doctor", data: { activeConversationId: "patient-1" } },
    ]);
    markDelivered.mockResolvedValue(null);

    await socket.handlers["send-message"]({
      appointmentId: "appt-1",
      message: "Hello doctor",
      clientMessageId: "client-1",
    });

    expect(sendChatNotification).toHaveBeenCalledWith(
      expect.objectContaining({
        recipientId: "doctor-1",
        messageId: "msg-1",
        conversationId: "patient-1",
        recipientIsViewing: true,
      }),
    );
  });

  it("skips FCM when the doctor is online on another screen (socket alerts)", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("patient-1", "PATIENT");
    ns.connectionListeners[0](socket);

    createMessage.mockResolvedValue(savedMessage);
    ns.fetchSockets.mockResolvedValue([
      { id: "socket-doctor", data: { activeConversationId: undefined } },
    ]);
    markDelivered.mockResolvedValue(null);

    await socket.handlers["send-message"]({
      appointmentId: "appt-1",
      message: "Hello doctor",
      clientMessageId: "client-1",
    });

    expect(sendChatNotification).toHaveBeenCalledWith(
      expect.objectContaining({
        recipientIsViewing: false,
        recipientOnline: true,
        appointmentId: "appt-1",
        senderId: "patient-1",
      }),
    );
  });

  it("requests FCM when the doctor has no chat socket (app killed)", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("patient-1", "PATIENT");
    ns.connectionListeners[0](socket);

    createMessage.mockResolvedValue(savedMessage);
    ns.fetchSockets.mockResolvedValue([]);
    markDelivered.mockResolvedValue(null);

    await socket.handlers["send-message"]({
      appointmentId: "appt-1",
      message: "Hello doctor",
      clientMessageId: "client-1",
    });

    expect(sendChatNotification).toHaveBeenCalledWith(
      expect.objectContaining({
        recipientIsViewing: false,
        recipientOnline: false,
        appointmentId: "appt-1",
      }),
    );
  });

  it("nacks unauthorized conversation access", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("other-patient", "PATIENT");
    ns.connectionListeners[0](socket);

    createMessage.mockRejectedValue(new Error("Access denied."));

    await socket.handlers["send-message"]({
      appointmentId: "appt-1",
      message: "Hello",
      clientMessageId: "client-x",
    });

    expect(socket.emit).toHaveBeenCalledWith(
      "message-ack",
      expect.objectContaining({
        ok: false,
        clientMessageId: "client-x",
        message: "Access denied.",
      }),
    );
    expect(ns.emitted.filter((item) => item.event === "new-message")).toEqual(
      [],
    );
  });
});

describe("initChatSocket join-chat", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    presenceConnect.mockResolvedValue({
      becameOnline: true,
      snapshot: { userId: "patient-1", online: true, lastSeen: null },
    });
    presenceSnapshot.mockResolvedValue({
      userId: "doctor-1",
      online: true,
      lastSeen: null,
    });
    findDoctorUserId.mockResolvedValue("doctor-1");
    markConversationRead.mockResolvedValue({
      messageIds: [],
      senderIds: [],
    });
  });

  it("joins the conversation room after access is verified", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("patient-1", "PATIENT");
    ns.connectionListeners[0](socket);

    assertChatAccess.mockResolvedValue({ patientId: "patient-1" });
    markConversationRead.mockResolvedValue({
      messageIds: [],
      senderIds: [],
    });

    await socket.handlers["join-chat"]({ appointmentId: "appt-1" });

    expect(assertChatAccess).toHaveBeenCalledWith(
      "appt-1",
      "patient-1",
      "PATIENT",
    );
    expect(socket.join).toHaveBeenCalledWith("conversation:patient-1");
    expect(socket.join).toHaveBeenCalledWith("presence:doctor-1");
    expect(socket.emit).toHaveBeenCalledWith(
      "presence",
      expect.objectContaining({ userId: "doctor-1", online: true }),
    );
  });

  it("does not join when access is denied", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("other-patient", "PATIENT");
    ns.connectionListeners[0](socket);

    assertChatAccess.mockRejectedValue(new Error("Access denied."));

    await socket.handlers["join-chat"]({ appointmentId: "appt-1" });

    expect(socket.join).not.toHaveBeenCalledWith("conversation:patient-1");
    expect(socket.emit).toHaveBeenCalledWith(
      "chat-error",
      expect.objectContaining({ message: "Access denied." }),
    );
  });
});

describe("typing and receipts", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.useFakeTimers();
    presenceConnect.mockResolvedValue({
      becameOnline: true,
      snapshot: { userId: "patient-1", online: true, lastSeen: null },
    });
    presenceDisconnect.mockResolvedValue({
      becameOffline: true,
      snapshot: {
        userId: "patient-1",
        online: false,
        lastSeen: "2026-08-31T10:00:00.000Z",
      },
    });
    markConversationRead.mockResolvedValue({
      messageIds: [],
      senderIds: [],
    });
    presenceSnapshot.mockResolvedValue({
      userId: "patient-1",
      online: true,
      lastSeen: null,
    });
    findDoctorUserId.mockResolvedValue("doctor-1");
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  it("forwards typing:start to the conversation after access is verified", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("patient-1", "PATIENT");
    ns.connectionListeners[0](socket);
    assertChatAccess.mockResolvedValue({ patientId: "patient-1" });

    await socket.handlers["typing:start"]({ appointmentId: "appt-1" });

    expect(assertChatAccess).toHaveBeenCalledWith(
      "appt-1",
      "patient-1",
      "PATIENT",
    );
    expect(ns.emitted).toContainEqual({
      rooms: ["conversation:patient-1"],
      event: "typing",
      payload: {
        conversationId: "patient-1",
        userId: "patient-1",
        role: "PATIENT",
        typing: true,
      },
      except: "socket-patient",
    });
  });

  it("rejects typing in an unauthorized conversation", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("other-patient", "PATIENT");
    ns.connectionListeners[0](socket);
    assertChatAccess.mockRejectedValue(new Error("Access denied."));

    await socket.handlers["typing:start"]({ appointmentId: "appt-1" });

    expect(socket.emit).toHaveBeenCalledWith(
      "chat-error",
      expect.objectContaining({ message: "Access denied." }),
    );
    expect(ns.emitted.filter((item) => item.event === "typing")).toEqual([]);
  });

  it("acks delivered only for the authenticated recipient", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("doctor-1", "DOCTOR");
    ns.connectionListeners[0](socket);
    markDeliveredMany.mockResolvedValue([
      {
        id: "msg-1",
        senderId: "patient-1",
        clientMessageId: "client-1",
        deliveredAt: "2026-08-31T10:00:01.000Z",
      },
    ]);

    await socket.handlers["ack-delivered"]({ messageIds: ["msg-1"] });

    expect(markDeliveredMany).toHaveBeenCalledWith(["msg-1"], "doctor-1");
    expect(ns.emitted).toContainEqual({
      rooms: ["user:patient-1"],
      event: "message-delivered",
      payload: {
        messageId: "msg-1",
        clientMessageId: "client-1",
        deliveredAt: "2026-08-31T10:00:01.000Z",
      },
    });
  });

  it("broadcasts offline presence when the last socket disconnects", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("patient-1", "PATIENT");
    ns.connectionListeners[0](socket);

    await socket.handlers.disconnect({});

    expect(presenceDisconnect).toHaveBeenCalledWith(
      "patient-1",
      "socket-patient",
    );
    expect(ns.emitted).toContainEqual({
      rooms: ["presence:patient-1"],
      event: "presence",
      payload: {
        userId: "patient-1",
        online: false,
        lastSeen: "2026-08-31T10:00:00.000Z",
      },
    });
  });

  it("emits message-read when join-chat marks inbound messages read", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("doctor-1", "DOCTOR");
    ns.connectionListeners[0](socket);
    assertChatAccess.mockResolvedValue({ patientId: "patient-1" });
    markConversationRead.mockResolvedValue({
      messageIds: ["msg-1", "msg-2"],
      senderIds: ["patient-1"],
    });

    await socket.handlers["join-chat"]({ appointmentId: "appt-1" });

    expect(markConversationRead).toHaveBeenCalledWith(
      "appt-1",
      "doctor-1",
      "DOCTOR",
    );
    expect(ns.emitted).toContainEqual({
      rooms: ["user:patient-1"],
      event: "message-read",
      payload: {
        appointmentId: "appt-1",
        conversationId: "patient-1",
        messageIds: ["msg-1", "msg-2"],
        readerId: "doctor-1",
      },
    });
  });

  it("rejects mark-read when the user cannot access the conversation", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("other-patient", "PATIENT");
    ns.connectionListeners[0](socket);
    assertChatAccess.mockRejectedValue(new Error("Access denied."));

    await socket.handlers["mark-read"]({ appointmentId: "appt-1" });

    expect(markConversationRead).not.toHaveBeenCalled();
    expect(socket.emit).toHaveBeenCalledWith(
      "chat-error",
      expect.objectContaining({ message: "Access denied." }),
    );
  });

  it("does not persist typing events", async () => {
    const ns = createNamespace();
    initChatSocket({ of: () => ns } as never);
    const socket = createSocket("patient-1", "PATIENT");
    ns.connectionListeners[0](socket);
    assertChatAccess.mockResolvedValue({ patientId: "patient-1" });

    await socket.handlers["typing:start"]({ appointmentId: "appt-1" });
    await socket.handlers["typing:stop"]({ appointmentId: "appt-1" });

    expect(createMessage).not.toHaveBeenCalled();
    expect(markDelivered).not.toHaveBeenCalled();
    expect(ns.emitted.filter((item) => item.event === "typing")).toHaveLength(2);
  });
});
