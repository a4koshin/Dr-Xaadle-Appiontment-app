import { beforeEach, describe, expect, it, vi } from "vitest";

vi.mock("../config/prisma", () => ({
  default: {
    call: {
      findFirst: vi.fn(),
      findUnique: vi.fn(),
      findMany: vi.fn(),
      create: vi.fn(),
      update: vi.fn(),
    },
    appointment: {
      findUnique: vi.fn(),
    },
    chatMessage: {
      create: vi.fn(),
    },
    user: {
      findMany: vi.fn(),
    },
  },
}));

vi.mock("./chatService", () => ({
  chatService: {
    assertChatAccess: vi.fn(),
    findDoctorUserId: vi.fn(),
    createCallSystemMessage: vi.fn(),
    userRoom: (id: string) => `user:${id}`,
    conversationRoom: (id: string) => `conversation:${id}`,
  },
}));

import prisma from "../config/prisma";
import { chatService } from "./chatService";
import { audioCallService } from "./audioCallService";

const ringingCall = {
  id: "call-1",
  callerId: "doctor-1",
  receiverId: "patient-1",
  appointmentId: "appt-1",
  type: "audio",
  status: "ringing",
  startedAt: new Date("2026-08-31T12:00:00.000Z"),
  answeredAt: null,
  endedAt: null,
  duration: null,
  createdAt: new Date("2026-08-31T12:00:00.000Z"),
  updatedAt: new Date("2026-08-31T12:00:00.000Z"),
};

describe("audioCallService.initiate", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(chatService.assertChatAccess).mockResolvedValue({
      patientId: "patient-1",
      status: "APPROVED",
      completedAt: null,
    } as never);
    vi.mocked(chatService.findDoctorUserId).mockResolvedValue("doctor-1");
    vi.mocked(prisma.call.findFirst).mockResolvedValue(null);
    vi.mocked(prisma.user.findMany).mockResolvedValue([
      { id: "doctor-1", fullName: "Dr Xaadle", avatarUrl: null },
      { id: "patient-1", fullName: "Amina", avatarUrl: null },
    ] as never);
  });

  it("creates a ringing audio call when both parties are free", async () => {
    vi.mocked(prisma.call.create).mockResolvedValue(ringingCall as never);

    const result = await audioCallService.initiate(
      "appt-1",
      "doctor-1",
      "DOCTOR",
    );

    expect(result.busy).toBe(false);
    expect(result.call.callId).toBe("call-1");
    expect(result.call.callerId).toBe("doctor-1");
    expect(result.call.receiverId).toBe("patient-1");
    expect(result.call.type).toBe("audio");
    expect(result.call.status).toBe("ringing");
  });

  it("creates a ringing video call when type is video", async () => {
    vi.mocked(prisma.call.create).mockResolvedValue({
      ...ringingCall,
      type: "video",
    } as never);

    const result = await audioCallService.initiate(
      "appt-1",
      "doctor-1",
      "DOCTOR",
      "video",
    );

    expect(result.call.type).toBe("video");
    expect(prisma.call.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ type: "video" }),
      }),
    );
  });

  it("records busy instead of ringing when the receiver is in another call", async () => {
    vi.mocked(prisma.call.findFirst)
      .mockResolvedValueOnce(null)
      .mockResolvedValueOnce(ringingCall as never);
    vi.mocked(prisma.call.create).mockResolvedValue({
      ...ringingCall,
      id: "call-busy",
      status: "busy",
      endedAt: new Date(),
      duration: 0,
    } as never);

    const result = await audioCallService.initiate(
      "appt-1",
      "doctor-1",
      "DOCTOR",
    );

    expect(result.busy).toBe(true);
    expect(result.call.status).toBe("busy");
  });

  it("rejects a patient calling someone else's appointment", async () => {
    vi.mocked(chatService.assertChatAccess).mockRejectedValue(
      new Error("Access denied."),
    );

    await expect(
      audioCallService.initiate("appt-1", "other-patient", "PATIENT"),
    ).rejects.toThrow("Access denied.");
    expect(prisma.call.create).not.toHaveBeenCalled();
  });

  it("rejects calls after the 24h completed follow-up window", async () => {
    vi.mocked(chatService.assertChatAccess).mockResolvedValue({
      patientId: "patient-1",
      status: "COMPLETED",
      completedAt: new Date(Date.now() - 25 * 60 * 60 * 1000),
    } as never);

    await expect(
      audioCallService.initiate("appt-1", "doctor-1", "DOCTOR"),
    ).rejects.toThrow(/Call window ended/);
    expect(prisma.call.create).not.toHaveBeenCalled();
  });

  it("allows calls within 24h after completion while chat remains accessible", async () => {
    vi.mocked(chatService.assertChatAccess).mockResolvedValue({
      patientId: "patient-1",
      status: "COMPLETED",
      completedAt: new Date(Date.now() - 60 * 60 * 1000),
    } as never);
    vi.mocked(prisma.call.create).mockResolvedValue(ringingCall as never);

    const result = await audioCallService.initiate(
      "appt-1",
      "doctor-1",
      "DOCTOR",
    );

    expect(result.busy).toBe(false);
    expect(chatService.assertChatAccess).toHaveBeenCalled();
  });
});

describe("audioCallService.assertCallParticipant", () => {
  it("rejects a user who is not on the call", async () => {
    vi.mocked(prisma.call.findUnique).mockResolvedValue(ringingCall as never);

    await expect(
      audioCallService.assertCallParticipant("call-1", "stranger"),
    ).rejects.toThrow("Access denied.");
  });
});

describe("audioCallService.endCall", () => {
  it("saves duration and a connected system message", async () => {
    vi.mocked(prisma.call.findUnique).mockResolvedValue({
      ...ringingCall,
      status: "connected",
      answeredAt: new Date("2026-08-31T12:00:00.000Z"),
    } as never);
    vi.mocked(prisma.call.update).mockResolvedValue({
      ...ringingCall,
      status: "ended",
      endedAt: new Date("2026-08-31T12:04:32.000Z"),
      duration: 272,
    } as never);
    vi.mocked(chatService.createCallSystemMessage).mockResolvedValue({
      id: "msg-call",
      message: "Audio call • 04:32",
      messageType: "call",
    } as never);

    const result = await audioCallService.endCall(
      "call-1",
      "doctor-1",
      "ended",
    );

    expect(result.call.status).toBe("ended");
    expect(result.call.duration).toBe(272);
    expect(chatService.createCallSystemMessage).toHaveBeenCalledWith(
      expect.objectContaining({
        text: "Audio call • 04:32",
        isRead: true,
      }),
    );
  });

  it("saves a missed system message when the call was not answered", async () => {
    vi.mocked(prisma.call.findUnique).mockResolvedValue(ringingCall as never);
    vi.mocked(prisma.call.update).mockResolvedValue({
      ...ringingCall,
      status: "declined",
      endedAt: new Date(),
      duration: null,
    } as never);
    vi.mocked(chatService.createCallSystemMessage).mockResolvedValue({
      id: "msg-missed",
      message: "Missed audio call",
      messageType: "call",
    } as never);

    const result = await audioCallService.endCall(
      "call-1",
      "patient-1",
      "declined",
    );

    expect(result.call.status).toBe("declined");
    expect(chatService.createCallSystemMessage).toHaveBeenCalledWith(
      expect.objectContaining({
        text: "Missed audio call",
        isRead: false,
      }),
    );
  });

  it("saves a video system message after a connected video call", async () => {
    vi.mocked(prisma.call.findUnique).mockResolvedValue({
      ...ringingCall,
      type: "video",
      status: "connected",
      answeredAt: new Date("2026-08-31T12:00:00.000Z"),
    } as never);
    vi.mocked(prisma.call.update).mockResolvedValue({
      ...ringingCall,
      type: "video",
      status: "ended",
      endedAt: new Date("2026-08-31T12:04:32.000Z"),
      duration: 272,
    } as never);
    vi.mocked(chatService.createCallSystemMessage).mockResolvedValue({
      id: "msg-video",
      message: "Video call • 04:32",
      messageType: "call",
    } as never);

    await audioCallService.endCall("call-1", "doctor-1", "ended");

    expect(chatService.createCallSystemMessage).toHaveBeenCalledWith(
      expect.objectContaining({
        text: "Video call • 04:32",
        isRead: true,
      }),
    );
  });
});

describe("audioCallService.listHistory", () => {
  it("labels incoming and outgoing calls for the current user", async () => {
    vi.mocked(prisma.call.findMany).mockResolvedValue([
      {
        ...ringingCall,
        status: "ended",
        duration: 40,
        caller: { fullName: "Dr Xaadle", avatarUrl: null },
        receiver: { fullName: "Amina", avatarUrl: null },
      },
    ] as never);

    const history = await audioCallService.listHistory("patient-1");
    expect(history[0].direction).toBe("incoming");
    expect(history[0].peerName).toBe("Dr Xaadle");
  });
});
