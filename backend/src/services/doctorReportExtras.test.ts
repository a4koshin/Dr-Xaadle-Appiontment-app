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
  percentChange,
  previousCalendarMonthRange,
  monthDateRange,
  buildReportCsv,
  metricChange,
} from "./doctorReportService";

const doctorUser = {
  id: "doctor-1",
  role: "DOCTOR",
  doctorProfile: { id: "profile-1" },
};

describe("percentChange", () => {
  it("returns null when previous is zero (no Infinity)", () => {
    expect(percentChange(10, 0)).toBeNull();
    expect(percentChange(0, 0)).toBeNull();
  });

  it("returns null for non-finite inputs", () => {
    expect(percentChange(Number.NaN, 5)).toBeNull();
    expect(percentChange(5, Number.POSITIVE_INFINITY)).toBeNull();
  });

  it("computes rounded percentage change", () => {
    expect(percentChange(150, 100)).toBe(50);
    expect(percentChange(90, 100)).toBe(-10);
  });
});

describe("previousCalendarMonthRange / monthDateRange", () => {
  it("resolves previous calendar month from a September range", () => {
    expect(previousCalendarMonthRange("2026-09-01", "2026-09-30")).toEqual({
      startDate: "2026-08-01",
      endDate: "2026-08-31",
    });
  });

  it("handles January rolling into previous year", () => {
    expect(previousCalendarMonthRange("2026-01-01", "2026-01-31")).toEqual({
      startDate: "2025-12-01",
      endDate: "2025-12-31",
    });
  });

  it("builds full month ranges for yearly breakdown", () => {
    expect(monthDateRange(2026, 1)).toEqual({
      startDate: "2026-02-01",
      endDate: "2026-02-28",
    });
  });
});

describe("buildReportCsv", () => {
  it("includes aggregate sections without medical content", () => {
    const csv = buildReportCsv({
      period: { start: "a", end: "b" },
      patients: { total: 1, new: 1, returning: 0, uniqueServed: 1 },
      consultations: {
        total: 2,
        completed: 1,
        cancelled: 0,
        pending: 1,
        missed: 0,
      },
      appointments: {
        total: 2,
        completed: 1,
        cancelled: 0,
        pending: 1,
        missed: 0,
      },
      revenue: { gross: 10, refunds: 0, fees: 0, net: 10 },
      calls: {
        total: 1,
        audio: 1,
        video: 0,
        answered: 1,
        missed: 0,
        rejected: 0,
        averageDurationSeconds: 30,
        totalDurationSeconds: 30,
      },
      chat: {
        messagesSent: 1,
        messagesReceived: 2,
        activeConversations: 1,
        unreadConversations: 0,
        averageResponseSeconds: null,
      },
    });

    expect(csv).toContain("Dr Xaadle Doctor Report");
    expect(csv).toContain("Revenue,Net,10");
    expect(csv).not.toContain("diagnosis");
    expect(csv).not.toContain("prescription");
  });
});

describe("doctorReportService.getComparison", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(prisma.user.findUnique).mockResolvedValue(doctorUser as never);
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([]);
    vi.mocked(prisma.appointment.groupBy).mockResolvedValue([]);
    vi.mocked(prisma.payment.aggregate).mockResolvedValue({
      _sum: { amount: null },
    } as never);
    vi.mocked(prisma.call.findMany).mockResolvedValue([]);
    vi.mocked(prisma.chatMessage.findMany).mockResolvedValue([]);
  });

  it("compares current month against previous month using getReports", async () => {
    const spy = vi.spyOn(doctorReportService, "getReports");

    const result = await doctorReportService.getComparison(
      "doctor-1",
      "2026-09-01",
      "2026-09-30",
    );

    expect(spy).toHaveBeenCalledWith("doctor-1", "2026-09-01", "2026-09-30");
    expect(spy).toHaveBeenCalledWith("doctor-1", "2026-08-01", "2026-08-31");
    expect(result.changes.revenue.percentChange).toBeNull();
    expect(result.changes.patients.previous).toBe(0);
    spy.mockRestore();
  });

  it("rejects non-doctor callers", async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue({
      id: "patient-1",
      role: "PATIENT",
      doctorProfile: null,
    } as never);

    await expect(
      doctorReportService.getComparison(
        "patient-1",
        "2026-09-01",
        "2026-09-30",
      ),
    ).rejects.toThrow(/Forbidden/);
  });
});

describe("doctorReportService.getYearlyBreakdown", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(prisma.user.findUnique).mockResolvedValue(doctorUser as never);
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([]);
    vi.mocked(prisma.appointment.groupBy).mockResolvedValue([]);
    vi.mocked(prisma.payment.aggregate).mockResolvedValue({
      _sum: { amount: null },
    } as never);
    vi.mocked(prisma.call.findMany).mockResolvedValue([]);
    vi.mocked(prisma.chatMessage.findMany).mockResolvedValue([]);
  });

  it("returns twelve months for the requested year", async () => {
    const result = await doctorReportService.getYearlyBreakdown(
      "doctor-1",
      2026,
    );

    expect(result.year).toBe(2026);
    expect(result.months).toHaveLength(12);
    expect(result.months[0]?.label).toBe("January");
    expect(result.months[11]?.label).toBe("December");
    expect(result.months[0]).toMatchObject({
      patients: 0,
      consultations: 0,
      revenue: 0,
      completed: 0,
      cancelled: 0,
      audioCalls: 0,
      videoCalls: 0,
    });
  });
});

describe("metricChange", () => {
  it("never exposes Infinity when previous is zero", () => {
    const change = metricChange(25, 0);
    expect(change.percentChange).toBeNull();
    expect(Number.isFinite(change.current)).toBe(true);
  });
});
