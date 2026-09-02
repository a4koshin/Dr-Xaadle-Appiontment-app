import { beforeEach, describe, expect, it, vi } from "vitest";
import type { Request, Response } from "express";

vi.mock("../services/doctorReportService", () => ({
  doctorReportService: {
    getReports: vi.fn(),
    getAnalytics: vi.fn(),
    getComparison: vi.fn(),
    getYearlyBreakdown: vi.fn(),
  },
  buildReportCsv: vi.fn(() => "csv-body\n"),
  DoctorReportsQuerySchema: {},
}));

vi.mock("pdfkit", () => {
  return {
    default: class FakePdf {
      pipe() {
        return this;
      }
      fontSize() {
        return this;
      }
      font() {
        return this;
      }
      text() {
        return this;
      }
      moveDown() {
        return this;
      }
      fillColor() {
        return this;
      }
      end() {
        return this;
      }
    },
  };
});

import { doctorReportController } from "../controllers/doctorReportController";
import {
  doctorReportService,
  buildReportCsv,
} from "../services/doctorReportService";

const emptySummary = {
  period: { start: "a", end: "b" },
  patients: { total: 0, new: 0, returning: 0, uniqueServed: 0 },
  consultations: {
    total: 0,
    completed: 0,
    cancelled: 0,
    pending: 0,
    missed: 0,
  },
  appointments: {
    total: 0,
    completed: 0,
    cancelled: 0,
    pending: 0,
    missed: 0,
  },
  revenue: { gross: 0, refunds: 0, fees: 0, net: 0 },
  calls: {
    total: 0,
    audio: 0,
    video: 0,
    answered: 0,
    missed: 0,
    rejected: 0,
    averageDurationSeconds: 0,
    totalDurationSeconds: 0,
  },
  chat: {
    messagesSent: 0,
    messagesReceived: 0,
    activeConversations: 0,
    unreadConversations: 0,
    averageResponseSeconds: null,
  },
};

function mockRes() {
  const res = {
    statusCode: 200,
    body: null as unknown,
    headers: {} as Record<string, string>,
    headersSent: false,
    status(code: number) {
      this.statusCode = code;
      return this;
    },
    json(payload: unknown) {
      this.body = payload;
      return this;
    },
    setHeader(key: string, value: string) {
      this.headers[key] = value;
      return this;
    },
    send(payload: unknown) {
      this.body = payload;
      return this;
    },
  };
  return res as unknown as Response & {
    statusCode: number;
    body: any;
    headers: Record<string, string>;
  };
}

describe("doctorReportController", () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it("passes authenticated user id (not a client doctorId) into the service", async () => {
    vi.mocked(doctorReportService.getReports).mockResolvedValue(
      emptySummary as never,
    );

    const req = {
      user: { id: "auth-doctor-id", role: "DOCTOR" },
      query: {
        startDate: "2026-09-01",
        endDate: "2026-09-30",
        doctorId: "attacker-supplied-id",
      },
    } as unknown as Request;

    const res = mockRes();
    await doctorReportController.getReports(req, res);

    expect(doctorReportService.getReports).toHaveBeenCalledWith(
      "auth-doctor-id",
      "2026-09-01",
      "2026-09-30",
    );
    expect(res.statusCode).toBe(200);
    expect(res.body.success).toBe(true);
  });

  it("returns 403 when the service rejects unauthorized access", async () => {
    vi.mocked(doctorReportService.getReports).mockRejectedValue(
      new Error("Forbidden. Doctor access required."),
    );

    const req = {
      user: { id: "patient-1", role: "PATIENT" },
      query: { startDate: "2026-09-01", endDate: "2026-09-30" },
    } as unknown as Request;

    const res = mockRes();
    await doctorReportController.getReports(req, res);

    expect(res.statusCode).toBe(403);
    expect(res.body.success).toBe(false);
  });

  it("exports CSV using getReports for the authenticated doctor only", async () => {
    vi.mocked(doctorReportService.getReports).mockResolvedValue(
      emptySummary as never,
    );

    const req = {
      user: { id: "auth-doctor-id", role: "DOCTOR" },
      query: {
        startDate: "2026-09-01",
        endDate: "2026-09-30",
        format: "csv",
        doctorId: "other-doctor",
      },
    } as unknown as Request;

    const res = mockRes();
    await doctorReportController.exportReport(req, res);

    expect(doctorReportService.getReports).toHaveBeenCalledWith(
      "auth-doctor-id",
      "2026-09-01",
      "2026-09-30",
    );
    expect(buildReportCsv).toHaveBeenCalled();
    expect(res.headers["Content-Type"]).toContain("text/csv");
    expect(res.body).toBe("csv-body\n");
  });

  it("exports PDF using getReports for the authenticated doctor only", async () => {
    vi.mocked(doctorReportService.getReports).mockResolvedValue(
      emptySummary as never,
    );

    const req = {
      user: { id: "auth-doctor-id", role: "DOCTOR" },
      query: {
        startDate: "2026-01-01",
        endDate: "2026-12-31",
        format: "pdf",
      },
    } as unknown as Request;

    const res = mockRes();
    await doctorReportController.exportReport(req, res);

    expect(doctorReportService.getReports).toHaveBeenCalledWith(
      "auth-doctor-id",
      "2026-01-01",
      "2026-12-31",
    );
    expect(res.headers["Content-Type"]).toBe("application/pdf");
  });

  it("forbids export when service denies access", async () => {
    vi.mocked(doctorReportService.getReports).mockRejectedValue(
      new Error("Forbidden. Doctor access required."),
    );

    const req = {
      user: { id: "patient-1", role: "PATIENT" },
      query: {
        startDate: "2026-09-01",
        endDate: "2026-09-30",
        format: "pdf",
      },
    } as unknown as Request;

    const res = mockRes();
    await doctorReportController.exportReport(req, res);

    expect(res.statusCode).toBe(403);
  });

  it("passes auth user into yearly breakdown", async () => {
    vi.mocked(doctorReportService.getYearlyBreakdown).mockResolvedValue({
      year: 2026,
      months: [],
    } as never);

    const req = {
      user: { id: "auth-doctor-id", role: "DOCTOR" },
      query: { year: "2026", doctorId: "evil" },
    } as unknown as Request;

    const res = mockRes();
    await doctorReportController.getYearlyBreakdown(req, res);

    expect(doctorReportService.getYearlyBreakdown).toHaveBeenCalledWith(
      "auth-doctor-id",
      2026,
    );
  });
});
