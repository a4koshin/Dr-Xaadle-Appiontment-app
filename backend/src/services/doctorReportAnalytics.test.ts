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
      findMany: vi.fn(),
    },
  },
}));

import prisma from "../config/prisma";
import {
  buildSeriesBuckets,
  classifyConsultationStatus,
  doctorReportService,
  parseLocalPeriodBounds,
} from "./doctorReportService";

const doctorUser = {
  id: "doctor-1",
  role: "DOCTOR",
  doctorProfile: { id: "profile-1" },
};

describe("buildSeriesBuckets", () => {
  it("builds daily buckets for a short range", () => {
    const { start, end } = parseLocalPeriodBounds("2026-09-01", "2026-09-03");
    const buckets = buildSeriesBuckets(start, end, "daily");
    expect(buckets.map((b) => b.key)).toEqual([
      "2026-09-01",
      "2026-09-02",
      "2026-09-03",
    ]);
  });

  it("builds monthly buckets", () => {
    const { start, end } = parseLocalPeriodBounds("2026-01-15", "2026-03-10");
    const buckets = buildSeriesBuckets(start, end, "monthly");
    expect(buckets.map((b) => b.key)).toEqual([
      "2026-01",
      "2026-02",
      "2026-03",
    ]);
  });

  it("builds yearly buckets for a large range", () => {
    const { start, end } = parseLocalPeriodBounds("2024-06-01", "2026-09-02");
    const buckets = buildSeriesBuckets(start, end, "yearly");
    expect(buckets.map((b) => b.key)).toEqual(["2024", "2025", "2026"]);
  });
});

describe("classifyConsultationStatus", () => {
  const now = new Date("2026-09-02T12:00:00");

  it("classifies completed cancelled and missed", () => {
    expect(
      classifyConsultationStatus(
        "COMPLETED",
        new Date("2026-09-01"),
        now,
      ),
    ).toBe("completed");
    expect(
      classifyConsultationStatus(
        "CANCELLED",
        new Date("2026-09-01"),
        now,
      ),
    ).toBe("cancelled");
    expect(
      classifyConsultationStatus(
        "APPROVED",
        new Date("2026-09-01T10:00:00"),
        now,
      ),
    ).toBe("missed");
    expect(
      classifyConsultationStatus(
        "APPROVED",
        new Date("2099-09-01T10:00:00"),
        now,
      ),
    ).toBe("other");
  });
});

describe("doctorReportService.getAnalytics", () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(prisma.user.findUnique).mockResolvedValue(doctorUser as never);
    vi.mocked(prisma.payment.findMany).mockResolvedValue([]);
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([]);
    vi.mocked(prisma.appointment.groupBy).mockResolvedValue([]);
  });

  it("returns zero-filled daily series when there is no data", async () => {
    const result = await doctorReportService.getAnalytics(
      "doctor-1",
      "2026-09-01",
      "2026-09-03",
      "daily",
      new Date("2026-09-04T12:00:00"),
    );

    expect(result.granularity).toBe("daily");
    expect(result.series).toHaveLength(3);
    expect(result.series.every((p) => p.revenue === 0)).toBe(true);
    expect(
      result.series.every(
        (p) =>
          p.consultations.completed === 0 &&
          p.consultations.cancelled === 0 &&
          p.consultations.missed === 0,
      ),
    ).toBe(true);
  });

  it("aggregates successful revenue only on daily buckets", async () => {
    vi.mocked(prisma.payment.findMany).mockResolvedValue([
      { amount: 10, paidAt: new Date(2026, 8, 1, 10) },
      { amount: 15, paidAt: new Date(2026, 8, 1, 18) },
      { amount: 20, paidAt: new Date(2026, 8, 2, 9) },
    ] as never);

    const result = await doctorReportService.getAnalytics(
      "doctor-1",
      "2026-09-01",
      "2026-09-02",
      "daily",
    );

    expect(prisma.payment.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          status: "SUCCESS",
        }),
      }),
    );
    expect(result.series[0]?.revenue).toBe(25);
    expect(result.series[1]?.revenue).toBe(20);
  });

  it("aggregates consultations on monthly buckets", async () => {
    const now = new Date(2026, 8, 15, 12);
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([
      {
        status: "COMPLETED",
        scheduledAt: new Date(2026, 0, 20, 10),
      },
      {
        status: "CANCELLED",
        scheduledAt: new Date(2026, 1, 5, 10),
      },
      {
        status: "APPROVED",
        scheduledAt: new Date(2026, 1, 2, 10),
      },
      {
        status: "DECLINED",
        scheduledAt: new Date(2026, 2, 1, 10),
      },
    ] as never);

    const result = await doctorReportService.getAnalytics(
      "doctor-1",
      "2026-01-01",
      "2026-03-31",
      "monthly",
      now,
    );

    expect(result.series.map((s) => s.key)).toEqual([
      "2026-01",
      "2026-02",
      "2026-03",
    ]);
    expect(result.series[0]?.consultations).toEqual({
      completed: 1,
      cancelled: 0,
      missed: 0,
    });
    expect(result.series[1]?.consultations).toEqual({
      completed: 0,
      cancelled: 1,
      missed: 1,
    });
    expect(result.series[2]?.consultations).toEqual({
      completed: 0,
      cancelled: 1,
      missed: 0,
    });
  });

  it("aggregates yearly revenue over a large date range", async () => {
    vi.mocked(prisma.payment.findMany).mockResolvedValue([
      { amount: 100, paidAt: new Date(2024, 6, 1) },
      { amount: 50, paidAt: new Date(2025, 0, 1) },
      { amount: 25, paidAt: new Date(2026, 8, 1) },
    ] as never);

    const result = await doctorReportService.getAnalytics(
      "doctor-1",
      "2024-01-01",
      "2026-12-31",
      "yearly",
    );

    expect(result.series).toHaveLength(3);
    expect(result.series.map((s) => s.revenue)).toEqual([100, 50, 25]);
  });

  it("uses three data queries (no N+1)", async () => {
    await doctorReportService.getAnalytics(
      "doctor-1",
      "2026-01-01",
      "2026-12-31",
      "monthly",
    );

    expect(prisma.payment.findMany).toHaveBeenCalledTimes(1);
    expect(prisma.appointment.findMany).toHaveBeenCalledTimes(1);
    expect(prisma.appointment.groupBy).toHaveBeenCalledTimes(1);
  });

  it("buckets new patients by first visit for growth charts", async () => {
    vi.mocked(prisma.appointment.groupBy).mockResolvedValue([
      { patientId: "p1", _min: { scheduledAt: new Date(2026, 0, 10) } },
      { patientId: "p2", _min: { scheduledAt: new Date(2026, 0, 20) } },
      { patientId: "p3", _min: { scheduledAt: new Date(2026, 1, 5) } },
      { patientId: "p4", _min: { scheduledAt: new Date(2025, 11, 1) } },
    ] as never);

    const result = await doctorReportService.getAnalytics(
      "doctor-1",
      "2026-01-01",
      "2026-03-31",
      "monthly",
    );

    expect(result.series[0]?.newPatients).toBe(2);
    expect(result.series[1]?.newPatients).toBe(1);
    expect(result.series[2]?.newPatients).toBe(0);
  });

  it("rejects non-doctor callers", async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue({
      id: "patient-1",
      role: "PATIENT",
      doctorProfile: null,
    } as never);

    await expect(
      doctorReportService.getAnalytics(
        "patient-1",
        "2026-09-01",
        "2026-09-30",
        "daily",
      ),
    ).rejects.toThrow(/Forbidden/);
  });
});
