import { beforeEach, describe, expect, it, vi } from "vitest";

vi.mock("../config/prisma", () => ({
  default: {
    appointment: {
      findUnique: vi.fn(),
      findMany: vi.fn(),
    },
    chatMessage: {
      findFirst: vi.fn(),
      findUnique: vi.fn(),
      findMany: vi.fn(),
      create: vi.fn(),
      update: vi.fn(),
      updateMany: vi.fn(),
      groupBy: vi.fn(),
    },
    user: {
      findFirst: vi.fn(),
      findUnique: vi.fn(),
      findMany: vi.fn(),
    },
  },
}));

vi.mock("../lib/fcm", () => ({
  FcmTitles: { NEW_CHAT_MESSAGE: "New Message" },
  sendPushNotification: vi.fn(),
}));

vi.mock("./presenceService", () => ({
  presenceService: {
    isOnline: vi.fn(() => false),
  },
}));

import prisma from "../config/prisma";
import { chatService, deriveDeliveryStatus } from "./chatService";
import { presenceService } from "./presenceService";

const appointment = {
  id: "appt-1",
  patientId: "patient-1",
  status: "APPROVED",
  patient: { id: "patient-1", fullName: "Amina", avatarUrl: null },
};

const doctor = { id: "doctor-1", fullName: "Dr Xaadle" };

function messageRecord(overrides: Record<string, unknown> = {}) {
  const now = new Date("2026-08-31T10:00:00.000Z");
  return {
    id: "msg-1",
    appointmentId: "appt-1",
    conversationId: "patient-1",
    senderId: "patient-1",
    receiverId: "doctor-1",
    message: "Hello doctor",
    messageType: "text",
    createdAt: now,
    updatedAt: now,
    isRead: false,
    readAt: null,
    deliveredAt: null,
    clientMessageId: "client-1",
    sender: { fullName: "Amina" },
    ...overrides,
  };
}

describe("deriveDeliveryStatus", () => {
  it("returns sent, delivered, then read", () => {
    expect(
      deriveDeliveryStatus({ isRead: false, deliveredAt: null }),
    ).toBe("sent");
    expect(
      deriveDeliveryStatus({
        isRead: false,
        deliveredAt: new Date(),
      }),
    ).toBe("delivered");
    expect(
      deriveDeliveryStatus({
        isRead: true,
        deliveredAt: new Date(),
      }),
    ).toBe("read");
  });
});

describe("chatService.createMessage", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue(
      appointment as never,
    );
    vi.mocked(prisma.user.findFirst).mockResolvedValue(doctor as never);
    vi.mocked(prisma.chatMessage.findFirst).mockResolvedValue(null);
  });

  it("saves a patient message for the doctor with clientMessageId", async () => {
    vi.mocked(prisma.chatMessage.create).mockResolvedValue(
      messageRecord() as never,
    );

    const saved = await chatService.createMessage(
      "appt-1",
      "patient-1",
      "PATIENT",
      "Hello doctor",
      { clientMessageId: "client-1" },
    );

    expect(saved.senderId).toBe("patient-1");
    expect(saved.receiverId).toBe("doctor-1");
    expect(saved.conversationId).toBe("patient-1");
    expect(saved.clientMessageId).toBe("client-1");
    expect(saved.deliveryStatus).toBe("sent");
    expect(prisma.chatMessage.create).toHaveBeenCalled();
  });

  it("lets the doctor reply to the patient", async () => {
    vi.mocked(prisma.chatMessage.create).mockResolvedValue(
      messageRecord({
        id: "msg-2",
        senderId: "doctor-1",
        receiverId: "patient-1",
        message: "Come in at 4",
        clientMessageId: "client-2",
        sender: { fullName: "Dr Xaadle" },
      }) as never,
    );

    const saved = await chatService.createMessage(
      "appt-1",
      "doctor-1",
      "DOCTOR",
      "Come in at 4",
      { clientMessageId: "client-2" },
    );

    expect(saved.senderId).toBe("doctor-1");
    expect(saved.receiverId).toBe("patient-1");
    expect(prisma.user.findFirst).not.toHaveBeenCalled();
  });

  it("stores multiple patient messages in send order", async () => {
    vi.mocked(prisma.chatMessage.create)
      .mockResolvedValueOnce(
        messageRecord({
          id: "msg-1",
          message: "First",
          clientMessageId: "client-a",
        }) as never,
      )
      .mockResolvedValueOnce(
        messageRecord({
          id: "msg-2",
          message: "Second",
          clientMessageId: "client-b",
          createdAt: new Date("2026-08-31T10:01:00.000Z"),
        }) as never,
      );

    const first = await chatService.createMessage(
      "appt-1",
      "patient-1",
      "PATIENT",
      "First",
      { clientMessageId: "client-a" },
    );
    const second = await chatService.createMessage(
      "appt-1",
      "patient-1",
      "PATIENT",
      "Second",
      { clientMessageId: "client-b" },
    );

    expect(first.id).toBe("msg-1");
    expect(second.id).toBe("msg-2");
    expect(prisma.chatMessage.create).toHaveBeenCalledTimes(2);
  });

  it("returns the existing row when a unique clientMessageId races", async () => {
    vi.mocked(prisma.chatMessage.create).mockRejectedValue({ code: "P2002" });
    vi.mocked(prisma.chatMessage.findFirst)
      .mockResolvedValueOnce(null)
      .mockResolvedValueOnce(messageRecord() as never);

    const saved = await chatService.createMessage(
      "appt-1",
      "patient-1",
      "PATIENT",
      "Hello doctor",
      { clientMessageId: "client-1" },
    );

    expect(saved.id).toBe("msg-1");
    expect(saved.clientMessageId).toBe("client-1");
  });

  it("returns the existing row when clientMessageId is sent twice", async () => {
    vi.mocked(prisma.chatMessage.findFirst).mockResolvedValue(
      messageRecord() as never,
    );

    const first = await chatService.createMessage(
      "appt-1",
      "patient-1",
      "PATIENT",
      "Hello doctor",
      { clientMessageId: "client-1" },
    );
    const second = await chatService.createMessage(
      "appt-1",
      "patient-1",
      "PATIENT",
      "Hello doctor",
      { clientMessageId: "client-1" },
    );

    expect(first.id).toBe(second.id);
    expect(prisma.chatMessage.create).not.toHaveBeenCalled();
  });

  it("rejects a patient sending into someone else's conversation", async () => {
    await expect(
      chatService.createMessage(
        "appt-1",
        "other-patient",
        "PATIENT",
        "Hello",
        { clientMessageId: "client-x" },
      ),
    ).rejects.toThrow("Access denied.");
    expect(prisma.chatMessage.create).not.toHaveBeenCalled();
  });

  it("rejects chat on a cancelled appointment", async () => {
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue({
      ...appointment,
      status: "CANCELLED",
    } as never);

    await expect(
      chatService.createMessage(
        "appt-1",
        "patient-1",
        "PATIENT",
        "Hello",
      ),
    ).rejects.toThrow("Chat is not available for this appointment.");
  });
});

describe("chatService.getMessages", () => {
  it("returns messages oldest-first so ordering stays stable", async () => {
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue(
      appointment as never,
    );
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([
      { id: "appt-1" },
    ] as never);
    const first = messageRecord({
      id: "msg-1",
      createdAt: new Date("2026-08-31T10:00:00.000Z"),
    });
    const second = messageRecord({
      id: "msg-2",
      createdAt: new Date("2026-08-31T10:01:00.000Z"),
      message: "Second",
      clientMessageId: "client-2",
    });
    vi.mocked(prisma.chatMessage.findMany).mockResolvedValue([
      first,
      second,
    ] as never);

    const messages = await chatService.getMessages(
      "appt-1",
      "patient-1",
      "PATIENT",
    );

    expect(messages.map((item) => item.id)).toEqual(["msg-1", "msg-2"]);
    expect(prisma.chatMessage.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        orderBy: { createdAt: "asc" },
      }),
    );
  });

  it("syncs only messages after since", async () => {
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue(
      appointment as never,
    );
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([
      { id: "appt-1" },
    ] as never);
    vi.mocked(prisma.chatMessage.findMany).mockResolvedValue([] as never);

    await chatService.getMessages("appt-1", "patient-1", "PATIENT", {
      since: "2026-08-31T10:00:00.000Z",
    });

    expect(prisma.chatMessage.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          createdAt: { gt: new Date("2026-08-31T10:00:00.000Z") },
        }),
      }),
    );
  });
});

describe("chat rooms", () => {
  it("uses user and conversation rooms", () => {
    expect(chatService.userRoom("patient-1")).toBe("user:patient-1");
    expect(chatService.conversationRoom("patient-1")).toBe(
      "conversation:patient-1",
    );
  });
});

describe("chatService.listConversations", () => {
  beforeEach(() => {
    vi.mocked(prisma.user.findMany).mockResolvedValue([
      { id: "patient-1", lastSeen: new Date("2026-08-31T08:00:00.000Z") },
    ] as never);
    vi.mocked(presenceService.isOnline).mockReturnValue(false);
  });

  it("includes unread counts for the recipient", async () => {
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([
      {
        ...appointment,
        scheduledAt: new Date("2026-08-31T09:00:00.000Z"),
        chatMessages: [messageRecord()],
      },
    ] as never);
    vi.mocked(prisma.chatMessage.groupBy).mockResolvedValue([
      { conversationId: "patient-1", _count: { _all: 3 } },
    ] as never);

    const conversations = await chatService.listConversations(
      "doctor-1",
      "DOCTOR",
    );

    expect(conversations[0].unreadCount).toBe(3);
    expect(conversations[0].conversationId).toBe("patient-1");
    expect(conversations[0].peerUserId).toBe("patient-1");
    expect(conversations[0].peerOnline).toBe(false);
    expect(conversations[0].peerLastSeen).toBe("2026-08-31T08:00:00.000Z");
  });

  it("keeps unread counts independent across conversations", async () => {
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([
      {
        ...appointment,
        scheduledAt: new Date("2026-08-31T09:00:00.000Z"),
        chatMessages: [messageRecord()],
      },
      {
        ...appointment,
        id: "appt-2",
        patientId: "patient-2",
        scheduledAt: new Date("2026-08-31T09:30:00.000Z"),
        patient: { id: "patient-2", fullName: "Hodan", avatarUrl: null },
        chatMessages: [],
      },
    ] as never);
    vi.mocked(prisma.chatMessage.groupBy).mockResolvedValue([
      { conversationId: "patient-1", _count: { _all: 3 } },
      { conversationId: "patient-2", _count: { _all: 1 } },
    ] as never);
    vi.mocked(prisma.user.findMany).mockResolvedValue([
      { id: "patient-1", lastSeen: null },
      { id: "patient-2", lastSeen: null },
    ] as never);
    vi.mocked(presenceService.isOnline).mockImplementation(
      (id: string) => id === "patient-2",
    );

    const conversations = await chatService.listConversations(
      "doctor-1",
      "DOCTOR",
    );

    const byPatient = Object.fromEntries(
      conversations.map((item) => [item.patientId, item]),
    );
    expect(byPatient["patient-1"].unreadCount).toBe(3);
    expect(byPatient["patient-2"].unreadCount).toBe(1);
    expect(byPatient["patient-2"].peerOnline).toBe(true);
  });
});

describe("chatService.markDelivered", () => {
  it("rejects a user who is not the recipient", async () => {
    vi.mocked(prisma.chatMessage.findUnique).mockResolvedValue(
      messageRecord() as never,
    );

    const result = await chatService.markDelivered("msg-1", "other-user");
    expect(result).toBeNull();
    expect(prisma.chatMessage.update).not.toHaveBeenCalled();
  });

  it("persists deliveredAt for the authorized recipient", async () => {
    vi.mocked(prisma.chatMessage.findUnique).mockResolvedValue(
      messageRecord() as never,
    );
    vi.mocked(prisma.chatMessage.update).mockResolvedValue(
      messageRecord({
        deliveredAt: new Date("2026-08-31T10:00:01.000Z"),
      }) as never,
    );

    const result = await chatService.markDelivered("msg-1", "doctor-1");

    expect(result?.deliveryStatus).toBe("delivered");
    expect(prisma.chatMessage.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: "msg-1" },
        data: { deliveredAt: expect.any(Date) },
      }),
    );
  });
});

describe("chatService.markConversationRead", () => {
  it("rejects unauthorized conversation access", async () => {
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue(
      appointment as never,
    );
    await expect(
      chatService.markConversationRead(
        "appt-1",
        "other-patient",
        "PATIENT",
      ),
    ).rejects.toThrow("Access denied.");
  });

  it("persists isRead and readAt for inbound messages", async () => {
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue(
      appointment as never,
    );
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([
      { id: "appt-1" },
    ] as never);
    vi.mocked(prisma.chatMessage.findMany).mockResolvedValue([
      { id: "msg-1", senderId: "patient-1" },
      { id: "msg-2", senderId: "patient-1" },
    ] as never);
    vi.mocked(prisma.chatMessage.updateMany).mockResolvedValue({
      count: 2,
    } as never);

    const result = await chatService.markConversationRead(
      "appt-1",
      "doctor-1",
      "DOCTOR",
    );

    expect(result.messageIds).toEqual(["msg-1", "msg-2"]);
    expect(result.senderIds).toEqual(["patient-1"]);
    expect(prisma.chatMessage.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          receiverId: "doctor-1",
          isRead: false,
        }),
      }),
    );
    expect(prisma.chatMessage.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          isRead: true,
          readAt: expect.any(Date),
        }),
      }),
    );
  });
});
