import { beforeEach, describe, expect, it, vi } from "vitest";

vi.mock("../config/prisma", () => ({
  default: {
    user: {
      findUnique: vi.fn(),
    },
    appointment: {
      findMany: vi.fn(),
      groupBy: vi.fn(),
    },
    payment: {
      aggregate: vi.fn(),
    },
    call: {
      findMany: vi.fn(),
    },
    chatMessage: {
      findMany: vi.fn(),
    },
  },
}));

import prisma from "../config/prisma";
import {
  doctorReportService,
  parseLocalPeriodBounds,
  DoctorReportsQuerySchema,
  classifyCallOutcome,
  computeAverageDoctorResponseSeconds,
} from "./doctorReportService";

const doctorUser = {
  id: "doctor-1",
  role: "DOCTOR",
  doctorProfile: { id: "profile-1" },
};

describe("parseLocalPeriodBounds", () => {
  it("builds inclusive local day bounds", () => {
    const { start, end } = parseLocalPeriodBounds("2026-09-01", "2026-09-02");
    expect(start.getFullYear()).toBe(2026);
    expect(start.getMonth()).toBe(8);
    expect(start.getDate()).toBe(1);
    expect(start.getHours()).toBe(0);
    expect(end.getDate()).toBe(2);
    expect(end.getHours()).toBe(23);
    expect(end.getMinutes()).toBe(59);
  });

  it("rejects startDate after endDate", () => {
    expect(() => parseLocalPeriodBounds("2026-09-10", "2026-09-01")).toThrow(
      /startDate must be before or equal to endDate/,
    );
  });

  it("allows equal start and end dates", () => {
    const { start, end } = parseLocalPeriodBounds("2026-09-01", "2026-09-01");
    expect(start.getTime()).toBeLessThan(end.getTime());
  });
});

describe("DoctorReportsQuerySchema", () => {
  it("validates YYYY-MM-DD and order", () => {
    expect(
      DoctorReportsQuerySchema.safeParse({
        startDate: "2026-09-01",
        endDate: "2026-09-30",
      }).success,
    ).toBe(true);

    expect(
      DoctorReportsQuerySchema.safeParse({
        startDate: "2026-09-30",
        endDate: "2026-09-01",
      }).success,
    ).toBe(false);

    expect(
      DoctorReportsQuerySchema.safeParse({
        startDate: "09-01-2026",
        endDate: "2026-09-30",
      }).success,
    ).toBe(false);
  });
});

describe("doctorReportService.getReports", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(prisma.user.findUnique).mockResolvedValue(doctorUser as never);
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([]);
    vi.mocked(prisma.appointment.groupBy).mockResolvedValue([]);
    vi.mocked(prisma.payment.aggregate).mockResolvedValue({
      _sum: { amount: null },
      _count: undefined,
      _avg: undefined,
      _min: undefined,
      _max: undefined,
    } as never);
    vi.mocked(prisma.call.findMany).mockResolvedValue([]);
    vi.mocked(prisma.chatMessage.findMany).mockResolvedValue([]);
  });

  it("rejects non-doctor callers (authorization)", async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue({
      id: "patient-1",
      role: "PATIENT",
      doctorProfile: null,
    } as never);

    await expect(
      doctorReportService.getReports("patient-1", "2026-09-01", "2026-09-30"),
    ).rejects.toThrow(/Forbidden/);

    expect(prisma.appointment.findMany).not.toHaveBeenCalled();
  });

  it("rejects missing doctor profile (authorization)", async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue({
      id: "doctor-1",
      role: "DOCTOR",
      doctorProfile: null,
    } as never);

    await expect(
      doctorReportService.getReports("doctor-1", "2026-09-01", "2026-09-30"),
    ).rejects.toThrow(/Forbidden/);
  });

  it("uses authenticated doctor id and never reads doctorId from query input", async () => {
    await doctorReportService.getReports(
      "doctor-1",
      "2026-09-01",
      "2026-09-30",
    );

    expect(prisma.user.findUnique).toHaveBeenCalledWith({
      where: { id: "doctor-1" },
      select: {
        id: true,
        role: true,
        doctorProfile: { select: { id: true } },
      },
    });
  });

  it("filters appointments and payments by the requested local date range", async () => {
    await doctorReportService.getReports(
      "doctor-1",
      "2026-09-01",
      "2026-09-07",
    );

    const { start, end } = parseLocalPeriodBounds("2026-09-01", "2026-09-07");

    expect(prisma.appointment.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {
          scheduledAt: { gte: start, lte: end },
        },
      }),
    );

    expect(prisma.payment.aggregate).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {
          paidAt: { gte: start, lte: end },
          status: { in: ["SUCCESS", "REFUNDED"] },
        },
      }),
    );

    expect(prisma.payment.aggregate).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {
          status: "REFUNDED",
          updatedAt: { gte: start, lte: end },
        },
      }),
    );
  });

  it("returns zeros for empty data (no null/NaN)", async () => {
    const result = await doctorReportService.getReports(
      "doctor-1",
      "2026-09-01",
      "2026-09-30",
    );

    expect(result.patients).toEqual({
      total: 0,
      new: 0,
      returning: 0,
      uniqueServed: 0,
    });
    expect(result.consultations).toEqual({
      total: 0,
      completed: 0,
      cancelled: 0,
      pending: 0,
      missed: 0,
    });
    expect(result.appointments).toEqual(result.consultations);
    expect(result.revenue).toEqual({
      gross: 0,
      refunds: 0,
      fees: 0,
      net: 0,
    });
    expect(result.calls).toEqual({
      total: 0,
      audio: 0,
      video: 0,
      answered: 0,
      missed: 0,
      rejected: 0,
      averageDurationSeconds: 0,
      totalDurationSeconds: 0,
    });
    expect(result.chat).toEqual({
      messagesSent: 0,
      messagesReceived: 0,
      activeConversations: 0,
      unreadConversations: 0,
      averageResponseSeconds: null,
    });
    expect(Number.isFinite(result.revenue.net)).toBe(true);
    expect(result.calls).not.toHaveProperty("cancelled");
  });

  it("aggregates consultations by status including missed approved visits", async () => {
    const past = new Date("2026-09-02T10:00:00");
    const future = new Date("2099-09-05T10:00:00");

    vi.mocked(prisma.appointment.findMany).mockResolvedValue([
      {
        id: "a1",
        patientId: "p1",
        status: "COMPLETED",
        scheduledAt: past,
        createdAt: past,
      },
      {
        id: "a2",
        patientId: "p2",
        status: "CANCELLED",
        scheduledAt: past,
        createdAt: past,
      },
      {
        id: "a3",
        patientId: "p3",
        status: "DECLINED",
        scheduledAt: past,
        createdAt: past,
      },
      {
        id: "a4",
        patientId: "p4",
        status: "PENDING",
        scheduledAt: past,
        createdAt: past,
      },
      {
        id: "a5",
        patientId: "p5",
        status: "APPROVED",
        scheduledAt: past,
        createdAt: past,
      },
      {
        id: "a6",
        patientId: "p6",
        status: "APPROVED",
        scheduledAt: future,
        createdAt: past,
      },
    ] as never);

    vi.mocked(prisma.appointment.groupBy).mockResolvedValue([
      { patientId: "p1", _min: { scheduledAt: past } },
      { patientId: "p2", _min: { scheduledAt: past } },
      { patientId: "p3", _min: { scheduledAt: past } },
      { patientId: "p4", _min: { scheduledAt: past } },
      { patientId: "p5", _min: { scheduledAt: past } },
      { patientId: "p6", _min: { scheduledAt: past } },
    ] as never);

    const result = await doctorReportService.getReports(
      "doctor-1",
      "2026-09-01",
      "2026-09-30",
    );

    expect(result.consultations).toEqual({
      total: 6,
      completed: 1,
      cancelled: 2,
      pending: 2,
      missed: 1,
    });
  });

  it("aggregates patient totals, new patients, and unique served", async () => {
    const inPeriod = new Date("2026-09-05T12:00:00");
    const beforePeriod = new Date("2026-08-01T12:00:00");

    vi.mocked(prisma.appointment.findMany).mockResolvedValue([
      {
        id: "a1",
        patientId: "p-new",
        status: "COMPLETED",
        scheduledAt: inPeriod,
        createdAt: inPeriod,
      },
      {
        id: "a2",
        patientId: "p-returning",
        status: "COMPLETED",
        scheduledAt: inPeriod,
        createdAt: inPeriod,
      },
      {
        id: "a3",
        patientId: "p-pending-only",
        status: "PENDING",
        scheduledAt: inPeriod,
        createdAt: inPeriod,
      },
    ] as never);

    vi.mocked(prisma.appointment.groupBy).mockResolvedValue([
      { patientId: "p-new", _min: { scheduledAt: inPeriod } },
      { patientId: "p-returning", _min: { scheduledAt: beforePeriod } },
      { patientId: "p-pending-only", _min: { scheduledAt: inPeriod } },
    ] as never);

    const result = await doctorReportService.getReports(
      "doctor-1",
      "2026-09-01",
      "2026-09-30",
    );

    expect(result.patients).toEqual({
      total: 3,
      new: 2,
      returning: 1,
      uniqueServed: 2,
    });
  });

  it("does not invent a rescheduled appointment status", async () => {
    const result = await doctorReportService.getReports(
      "doctor-1",
      "2026-09-01",
      "2026-09-30",
    );
    expect(result.appointments).not.toHaveProperty("rescheduled");
    expect(Object.keys(result.appointments).sort()).toEqual([
      "cancelled",
      "completed",
      "missed",
      "pending",
      "total",
    ]);
  });

  it("computes revenue from successful/paid transactions and refunds only", async () => {
    vi.mocked(prisma.payment.aggregate)
      .mockResolvedValueOnce({
        _sum: { amount: 50 },
      } as never)
      .mockResolvedValueOnce({
        _sum: { amount: 10 },
      } as never);

    const result = await doctorReportService.getReports(
      "doctor-1",
      "2026-09-01",
      "2026-09-30",
    );

    expect(result.revenue).toEqual({
      gross: 50,
      refunds: 10,
      fees: 0,
      net: 40,
    });

    const grossCall = vi.mocked(prisma.payment.aggregate).mock.calls[0]?.[0];
    expect(grossCall?.where).toMatchObject({
      status: { in: ["SUCCESS", "REFUNDED"] },
    });
    expect(grossCall?.where).not.toMatchObject({
      status: { in: expect.arrayContaining(["PENDING", "FAILED"]) },
    });
  });

  it("treats null payment aggregates as zero", async () => {
    vi.mocked(prisma.payment.aggregate).mockResolvedValue({
      _sum: { amount: null },
    } as never);

    const result = await doctorReportService.getReports(
      "doctor-1",
      "2026-09-01",
      "2026-09-30",
    );

    expect(result.revenue.gross).toBe(0);
    expect(result.revenue.refunds).toBe(0);
    expect(result.revenue.net).toBe(0);
  });

  it("aggregates call metadata by type and outcome without inventing cancelled", async () => {
    vi.mocked(prisma.call.findMany).mockResolvedValue([
      {
        type: "audio",
        status: "ended",
        answeredAt: new Date("2026-09-02T10:00:00"),
        duration: 120,
      },
      {
        type: "video",
        status: "ended",
        answeredAt: new Date("2026-09-02T11:00:00"),
        duration: 60,
      },
      {
        type: "audio",
        status: "missed",
        answeredAt: null,
        duration: null,
      },
      {
        type: "audio",
        status: "declined",
        answeredAt: null,
        duration: null,
      },
      {
        type: "video",
        status: "busy",
        answeredAt: null,
        duration: 0,
      },
    ] as never);

    const result = await doctorReportService.getReports(
      "doctor-1",
      "2026-09-01",
      "2026-09-30",
    );

    expect(result.calls).toEqual({
      total: 5,
      audio: 3,
      video: 2,
      answered: 2,
      missed: 1,
      rejected: 1,
      averageDurationSeconds: 90,
      totalDurationSeconds: 180,
    });
    expect(result.calls).not.toHaveProperty("cancelled");
    expect(prisma.call.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        select: {
          type: true,
          status: true,
          answeredAt: true,
          duration: true,
        },
      }),
    );
  });

  it("aggregates chat metadata without selecting message bodies", async () => {
    const t0 = new Date("2026-09-02T10:00:00");
    const t1 = new Date("2026-09-02T10:01:00");
    const t2 = new Date("2026-09-02T10:02:30");

    vi.mocked(prisma.chatMessage.findMany).mockResolvedValue([
      {
        conversationId: "patient-1",
        senderId: "patient-1",
        receiverId: "doctor-1",
        createdAt: t0,
        messageType: "text",
        isRead: false,
      },
      {
        conversationId: "patient-1",
        senderId: "doctor-1",
        receiverId: "patient-1",
        createdAt: t1,
        messageType: "text",
        isRead: true,
      },
      {
        conversationId: "patient-2",
        senderId: "patient-2",
        receiverId: "doctor-1",
        createdAt: t2,
        messageType: "text",
        isRead: false,
      },
      {
        conversationId: "patient-1",
        senderId: "doctor-1",
        receiverId: "patient-1",
        createdAt: t2,
        messageType: "call",
        isRead: true,
      },
    ] as never);

    const result = await doctorReportService.getReports(
      "doctor-1",
      "2026-09-01",
      "2026-09-30",
    );

    expect(result.chat).toEqual({
      messagesSent: 1,
      messagesReceived: 2,
      activeConversations: 2,
      unreadConversations: 2,
      averageResponseSeconds: 60,
    });

    const chatCall = vi.mocked(prisma.chatMessage.findMany).mock.calls[0]?.[0];
    expect(chatCall?.select).toEqual({
      conversationId: true,
      senderId: true,
      receiverId: true,
      createdAt: true,
      messageType: true,
      isRead: true,
    });
    expect(chatCall?.select).not.toHaveProperty("message");
  });
});

describe("classifyCallOutcome", () => {
  it("maps declined to rejected and answeredAt to answered", () => {
    expect(
      classifyCallOutcome({
        status: "declined",
        answeredAt: null,
      }),
    ).toBe("rejected");
    expect(
      classifyCallOutcome({
        status: "missed",
        answeredAt: null,
      }),
    ).toBe("missed");
    expect(
      classifyCallOutcome({
        status: "ended",
        answeredAt: new Date(),
      }),
    ).toBe("answered");
  });
});

describe("computeAverageDoctorResponseSeconds", () => {
  it("returns null without patient→doctor pairs", () => {
    expect(
      computeAverageDoctorResponseSeconds("doctor-1", [
        {
          conversationId: "p1",
          senderId: "doctor-1",
          createdAt: new Date(),
          messageType: "text",
        },
      ]),
    ).toBeNull();
  });

  it("averages reliable reply gaps and ignores call system rows", () => {
    const avg = computeAverageDoctorResponseSeconds("doctor-1", [
      {
        conversationId: "p1",
        senderId: "p1",
        createdAt: new Date("2026-09-02T10:00:00"),
        messageType: "text",
      },
      {
        conversationId: "p1",
        senderId: "doctor-1",
        createdAt: new Date("2026-09-02T10:02:00"),
        messageType: "text",
      },
      {
        conversationId: "p1",
        senderId: "doctor-1",
        createdAt: new Date("2026-09-02T10:03:00"),
        messageType: "call",
      },
      {
        conversationId: "p2",
        senderId: "p2",
        createdAt: new Date("2026-09-02T11:00:00"),
        messageType: "text",
      },
      {
        conversationId: "p2",
        senderId: "doctor-1",
        createdAt: new Date("2026-09-02T11:01:00"),
        messageType: "text",
      },
    ]);
    expect(avg).toBe(90);
  });
});
