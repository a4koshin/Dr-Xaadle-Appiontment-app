import { z } from "zod";
import prisma from "../config/prisma";

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;

export const ReportGranularitySchema = z.enum([
  "daily",
  "weekly",
  "monthly",
  "yearly",
]);

export type ReportGranularity = z.infer<typeof ReportGranularitySchema>;

export const DoctorReportsQuerySchema = z
  .object({
    startDate: z
      .string()
      .regex(DATE_RE, "startDate must be YYYY-MM-DD"),
    endDate: z.string().regex(DATE_RE, "endDate must be YYYY-MM-DD"),
  })
  .refine((value) => value.startDate <= value.endDate, {
    message: "startDate must be before or equal to endDate.",
    path: ["startDate"],
  });

export const DoctorReportAnalyticsQuerySchema = DoctorReportsQuerySchema.and(
  z.object({
    granularity: ReportGranularitySchema,
  }),
);

export const DoctorReportYearlyQuerySchema = z.object({
  year: z
    .string()
    .regex(/^\d{4}$/, "year must be YYYY")
    .transform((value) => Number(value))
    .refine((value) => value >= 2000 && value <= 2100, {
      message: "year must be between 2000 and 2100",
    }),
});

export const DoctorReportExportQuerySchema = DoctorReportsQuerySchema.and(
  z.object({
    format: z.enum(["pdf", "csv"]),
  }),
);

export type DoctorReportsQuery = z.infer<typeof DoctorReportsQuerySchema>;
export type DoctorReportAnalyticsQuery = z.infer<
  typeof DoctorReportAnalyticsQuerySchema
>;
export type DoctorReportYearlyQuery = z.infer<
  typeof DoctorReportYearlyQuerySchema
>;
export type DoctorReportExportQuery = z.infer<
  typeof DoctorReportExportQuerySchema
>;

export type DoctorReportsSummary = {
  period: { start: string; end: string };
  patients: {
    total: number;
    new: number;
    returning: number;
    uniqueServed: number;
  };
  /** Appointment/consultation outcomes in the selected period. */
  consultations: {
    total: number;
    completed: number;
    cancelled: number;
    pending: number;
    missed: number;
  };
  /**
   * Same appointment totals under the product name used by the UI.
   * Rescheduled is omitted — the DB has no RESCHEDULED status
   * (reschedule only updates scheduledAt).
   */
  appointments: {
    total: number;
    completed: number;
    cancelled: number;
    pending: number;
    missed: number;
  };
  revenue: {
    gross: number;
    refunds: number;
    fees: number;
    net: number;
  };
  /**
   * Call metadata only (no audio/video media).
   * Cancelled is omitted — caller cancel is persisted as `missed`.
   * Rejected maps to stored status `declined`.
   */
  calls: {
    total: number;
    audio: number;
    video: number;
    answered: number;
    missed: number;
    rejected: number;
    averageDurationSeconds: number;
    totalDurationSeconds: number;
  };
  /**
   * Chat metadata only — never includes message bodies or clinical content.
   * averageResponseSeconds is null when no reliable patient→doctor pairs exist.
   */
  chat: {
    messagesSent: number;
    messagesReceived: number;
    activeConversations: number;
    unreadConversations: number;
    averageResponseSeconds: number | null;
  };
};

export type DoctorReportSeriesPoint = {
  key: string;
  label: string;
  start: string;
  end: string;
  revenue: number;
  newPatients: number;
  consultations: {
    completed: number;
    cancelled: number;
    missed: number;
  };
};

export type DoctorReportAnalytics = {
  period: { start: string; end: string };
  granularity: ReportGranularity;
  series: DoctorReportSeriesPoint[];
};

export type DoctorReportMetricChange = {
  current: number;
  previous: number;
  /** Null when previous is 0 or change is non-finite — UI shows "No previous data". */
  percentChange: number | null;
};

export type DoctorReportComparison = {
  currentPeriod: { start: string; end: string };
  previousPeriod: { start: string; end: string };
  current: DoctorReportsSummary;
  previous: DoctorReportsSummary;
  changes: {
    revenue: DoctorReportMetricChange;
    patients: DoctorReportMetricChange;
    consultations: DoctorReportMetricChange;
    completed: DoctorReportMetricChange;
    cancelled: DoctorReportMetricChange;
  };
};

export type DoctorReportYearMonthRow = {
  month: number;
  label: string;
  startDate: string;
  endDate: string;
  patients: number;
  consultations: number;
  revenue: number;
  completed: number;
  cancelled: number;
  audioCalls: number;
  videoCalls: number;
};

export type DoctorReportYearlyBreakdown = {
  year: number;
  months: DoctorReportYearMonthRow[];
};

const MONTH_LABELS = [
  "January",
  "February",
  "March",
  "April",
  "May",
  "June",
  "July",
  "August",
  "September",
  "October",
  "November",
  "December",
] as const;

/** Safe percent change. Never returns Infinity/NaN — null means "No previous data". */
export function percentChange(
  current: number,
  previous: number,
): number | null {
  if (!Number.isFinite(current) || !Number.isFinite(previous)) {
    return null;
  }
  if (previous === 0) {
    return null;
  }
  const value = ((current - previous) / previous) * 100;
  if (!Number.isFinite(value)) {
    return null;
  }
  return Math.round(value * 10) / 10;
}

export function metricChange(
  current: number,
  previous: number,
): DoctorReportMetricChange {
  return {
    current: Number.isFinite(current) ? current : 0,
    previous: Number.isFinite(previous) ? previous : 0,
    percentChange: percentChange(current, previous),
  };
}

/** Previous calendar month bounds for a local YYYY-MM-DD range. */
export function previousCalendarMonthRange(
  startDate: string,
  endDate: string,
): { startDate: string; endDate: string } {
  const { start } = parseLocalPeriodBounds(startDate, endDate);
  const prevMonthCursor = new Date(start.getFullYear(), start.getMonth() - 1, 1);
  const prevStart = formatLocalDateKey(prevMonthCursor);
  const prevEndDate = new Date(
    prevMonthCursor.getFullYear(),
    prevMonthCursor.getMonth() + 1,
    0,
  );
  const prevEnd = formatLocalDateKey(prevEndDate);
  return { startDate: prevStart, endDate: prevEnd };
}

export function monthDateRange(
  year: number,
  monthIndex0: number,
): { startDate: string; endDate: string } {
  const start = new Date(year, monthIndex0, 1);
  const end = new Date(year, monthIndex0 + 1, 0);
  return {
    startDate: formatLocalDateKey(start),
    endDate: formatLocalDateKey(end),
  };
}

/** Build CSV from the same DoctorReportsSummary used by the dashboard. */
export function buildReportCsv(summary: DoctorReportsSummary): string {
  const lines: string[] = [
    "Dr Xaadle Doctor Report",
    `Period start,${summary.period.start}`,
    `Period end,${summary.period.end}`,
    "",
    "Section,Metric,Value",
    `Patients,Total,${summary.patients.total}`,
    `Patients,New,${summary.patients.new}`,
    `Patients,Returning,${summary.patients.returning}`,
    `Patients,Unique served,${summary.patients.uniqueServed}`,
    `Consultations,Total,${summary.consultations.total}`,
    `Consultations,Completed,${summary.consultations.completed}`,
    `Consultations,Pending,${summary.consultations.pending}`,
    `Consultations,Cancelled,${summary.consultations.cancelled}`,
    `Consultations,Missed,${summary.consultations.missed}`,
    `Appointments,Total,${summary.appointments.total}`,
    `Appointments,Completed,${summary.appointments.completed}`,
    `Appointments,Pending,${summary.appointments.pending}`,
    `Appointments,Cancelled,${summary.appointments.cancelled}`,
    `Appointments,Missed,${summary.appointments.missed}`,
    `Revenue,Gross,${summary.revenue.gross}`,
    `Revenue,Refunds,${summary.revenue.refunds}`,
    `Revenue,Fees,${summary.revenue.fees}`,
    `Revenue,Net,${summary.revenue.net}`,
    `Calls,Total,${summary.calls.total}`,
    `Calls,Audio,${summary.calls.audio}`,
    `Calls,Video,${summary.calls.video}`,
    `Calls,Answered,${summary.calls.answered}`,
    `Calls,Missed,${summary.calls.missed}`,
    `Calls,Rejected,${summary.calls.rejected}`,
    `Calls,Average duration seconds,${summary.calls.averageDurationSeconds}`,
    `Calls,Total duration seconds,${summary.calls.totalDurationSeconds}`,
    `Chat,Messages sent,${summary.chat.messagesSent}`,
    `Chat,Messages received,${summary.chat.messagesReceived}`,
    `Chat,Active conversations,${summary.chat.activeConversations}`,
    `Chat,Unread conversations,${summary.chat.unreadConversations}`,
    `Chat,Average response seconds,${summary.chat.averageResponseSeconds ?? ""}`,
  ];
  return `${lines.join("\n")}\n`;
}

/** Local calendar day bounds — same strategy as homeService / doctor dashboard. */
export function parseLocalPeriodBounds(startDate: string, endDate: string) {
  if (!DATE_RE.test(startDate) || !DATE_RE.test(endDate)) {
    throw new Error("Dates must be YYYY-MM-DD.");
  }
  if (startDate > endDate) {
    throw new Error("startDate must be before or equal to endDate.");
  }

  const [sy, sm, sd] = startDate.split("-").map(Number);
  const [ey, em, ed] = endDate.split("-").map(Number);

  const start = new Date(sy, sm - 1, sd, 0, 0, 0, 0);
  const end = new Date(ey, em - 1, ed, 23, 59, 59, 999);

  return { start, end };
}

function safeNumber(value: number | null | undefined): number {
  if (value == null || !Number.isFinite(value)) {
    return 0;
  }
  return value;
}

function roundMoney(value: number): number {
  return Math.round(safeNumber(value) * 100) / 100;
}

function pad2(value: number): string {
  return String(value).padStart(2, "0");
}

export function formatLocalDateKey(date: Date): string {
  return `${date.getFullYear()}-${pad2(date.getMonth() + 1)}-${pad2(date.getDate())}`;
}

export function startOfLocalWeek(date: Date): Date {
  const day = new Date(date.getFullYear(), date.getMonth(), date.getDate());
  const mondayOffset = (day.getDay() + 6) % 7; // Mon=0 ... Sun=6
  day.setDate(day.getDate() - mondayOffset);
  day.setHours(0, 0, 0, 0);
  return day;
}

export function bucketKeyForDate(
  date: Date,
  granularity: ReportGranularity,
): string {
  switch (granularity) {
    case "daily":
      return formatLocalDateKey(date);
    case "weekly":
      return `W:${formatLocalDateKey(startOfLocalWeek(date))}`;
    case "monthly":
      return `${date.getFullYear()}-${pad2(date.getMonth() + 1)}`;
    case "yearly":
      return `${date.getFullYear()}`;
  }
}

export type SeriesBucket = {
  key: string;
  label: string;
  start: Date;
  end: Date;
};

export function buildSeriesBuckets(
  rangeStart: Date,
  rangeEnd: Date,
  granularity: ReportGranularity,
): SeriesBucket[] {
  const buckets: SeriesBucket[] = [];
  const cursor = new Date(
    rangeStart.getFullYear(),
    rangeStart.getMonth(),
    rangeStart.getDate(),
    0,
    0,
    0,
    0,
  );
  const limit = new Date(
    rangeEnd.getFullYear(),
    rangeEnd.getMonth(),
    rangeEnd.getDate(),
    0,
    0,
    0,
    0,
  );

  // Safety for very large spans.
  const maxBuckets = 400;
  let guard = 0;

  while (cursor.getTime() <= limit.getTime() && guard < maxBuckets) {
    guard += 1;
    let bucketStart: Date;
    let bucketEnd: Date;
    let label: string;
    let key: string;

    if (granularity === "daily") {
      bucketStart = new Date(cursor);
      bucketEnd = new Date(
        cursor.getFullYear(),
        cursor.getMonth(),
        cursor.getDate(),
        23,
        59,
        59,
        999,
      );
      key = formatLocalDateKey(bucketStart);
      label = key;
      cursor.setDate(cursor.getDate() + 1);
    } else if (granularity === "weekly") {
      const weekStart = startOfLocalWeek(cursor);
      bucketStart =
        weekStart.getTime() < rangeStart.getTime()
          ? new Date(
              rangeStart.getFullYear(),
              rangeStart.getMonth(),
              rangeStart.getDate(),
            )
          : weekStart;
      const weekEnd = new Date(weekStart);
      weekEnd.setDate(weekEnd.getDate() + 6);
      weekEnd.setHours(23, 59, 59, 999);
      bucketEnd =
        weekEnd.getTime() > rangeEnd.getTime() ? new Date(rangeEnd) : weekEnd;
      key = `W:${formatLocalDateKey(weekStart)}`;
      label = formatLocalDateKey(weekStart);
      cursor.setTime(weekStart.getTime());
      cursor.setDate(cursor.getDate() + 7);
    } else if (granularity === "monthly") {
      const monthStart = new Date(cursor.getFullYear(), cursor.getMonth(), 1);
      bucketStart =
        monthStart.getTime() < rangeStart.getTime()
          ? new Date(
              rangeStart.getFullYear(),
              rangeStart.getMonth(),
              rangeStart.getDate(),
            )
          : monthStart;
      const monthEnd = new Date(
        cursor.getFullYear(),
        cursor.getMonth() + 1,
        0,
        23,
        59,
        59,
        999,
      );
      bucketEnd =
        monthEnd.getTime() > rangeEnd.getTime()
          ? new Date(rangeEnd)
          : monthEnd;
      key = `${cursor.getFullYear()}-${pad2(cursor.getMonth() + 1)}`;
      label = key;
      cursor.setMonth(cursor.getMonth() + 1, 1);
    } else {
      const yearStart = new Date(cursor.getFullYear(), 0, 1);
      bucketStart =
        yearStart.getTime() < rangeStart.getTime()
          ? new Date(
              rangeStart.getFullYear(),
              rangeStart.getMonth(),
              rangeStart.getDate(),
            )
          : yearStart;
      const yearEnd = new Date(cursor.getFullYear(), 11, 31, 23, 59, 59, 999);
      bucketEnd =
        yearEnd.getTime() > rangeEnd.getTime() ? new Date(rangeEnd) : yearEnd;
      key = `${cursor.getFullYear()}`;
      label = key;
      cursor.setFullYear(cursor.getFullYear() + 1, 0, 1);
    }

    buckets.push({
      key,
      label,
      start: bucketStart,
      end: bucketEnd,
    });
  }

  return buckets;
}

export function classifyConsultationStatus(
  status: string,
  scheduledAt: Date,
  now: Date,
): "completed" | "cancelled" | "missed" | "other" {
  if (status === "COMPLETED") {
    return "completed";
  }
  if (status === "CANCELLED" || status === "DECLINED") {
    return "cancelled";
  }
  if (status === "APPROVED" && scheduledAt.getTime() < now.getTime()) {
    return "missed";
  }
  return "other";
}

export function normalizeReportCallType(type: string | null | undefined): "audio" | "video" {
  return type === "video" ? "video" : "audio";
}

/**
 * Answered = answeredAt set (connected/ended). Rejected = declined.
 * Cancelled is never a persisted status (mapped to missed on write).
 */
export function classifyCallOutcome(call: {
  status: string;
  answeredAt: Date | null;
}): "answered" | "missed" | "rejected" | "other" {
  if (call.answeredAt != null || call.status === "ended") {
    return "answered";
  }
  if (call.status === "declined") {
    return "rejected";
  }
  if (call.status === "missed") {
    return "missed";
  }
  return "other";
}

type ChatTurnMessage = {
  conversationId: string;
  senderId: string;
  createdAt: Date;
  messageType: string;
};

/**
 * Average seconds from a patient text message to the next doctor text reply
 * in the same conversation. Returns null when no complete pairs exist.
 */
export function computeAverageDoctorResponseSeconds(
  doctorUserId: string,
  messages: ChatTurnMessage[],
): number | null {
  const byConversation = new Map<string, ChatTurnMessage[]>();
  for (const message of messages) {
    if (message.messageType === "call") {
      continue;
    }
    const list = byConversation.get(message.conversationId) ?? [];
    list.push(message);
    byConversation.set(message.conversationId, list);
  }

  let totalSeconds = 0;
  let pairCount = 0;

  for (const list of byConversation.values()) {
    list.sort((a, b) => a.createdAt.getTime() - b.createdAt.getTime());
    for (let i = 0; i < list.length; i += 1) {
      const current = list[i];
      if (current.senderId === doctorUserId) {
        continue;
      }
      for (let j = i + 1; j < list.length; j += 1) {
        const reply = list[j];
        if (reply.senderId === doctorUserId) {
          const deltaMs =
            reply.createdAt.getTime() - current.createdAt.getTime();
          if (deltaMs >= 0) {
            totalSeconds += Math.floor(deltaMs / 1000);
            pairCount += 1;
          }
          break;
        }
        // Another patient message before a doctor reply — wait for the reply.
      }
    }
  }

  if (pairCount === 0) {
    return null;
  }
  return Math.round(totalSeconds / pairCount);
}

async function assertDoctorAccess(doctorUserId: string) {
  const doctor = await prisma.user.findUnique({
    where: { id: doctorUserId },
    select: {
      id: true,
      role: true,
      doctorProfile: { select: { id: true } },
    },
  });

  if (!doctor || doctor.role !== "DOCTOR" || !doctor.doctorProfile) {
    throw new Error("Forbidden. Doctor access required.");
  }

  return doctor;
}

/**
 * Doctor practice reports for the authenticated doctor.
 * Reuses Appointment, Payment, and User (patient) models — no new tables.
 */
export const doctorReportService = {
  getReports: async (
    doctorUserId: string,
    startDate: string,
    endDate: string,
  ): Promise<DoctorReportsSummary> => {
    await assertDoctorAccess(doctorUserId);

    const { start, end } = parseLocalPeriodBounds(startDate, endDate);
    const now = new Date();

    const appointments = await prisma.appointment.findMany({
      where: {
        scheduledAt: { gte: start, lte: end },
      },
      select: {
        id: true,
        patientId: true,
        status: true,
        scheduledAt: true,
        createdAt: true,
      },
    });

    const patientIdsInPeriod = new Set(appointments.map((a) => a.patientId));

    let newPatients = 0;
    if (patientIdsInPeriod.size > 0) {
      const firstAppointments = await prisma.appointment.groupBy({
        by: ["patientId"],
        where: {
          patientId: { in: [...patientIdsInPeriod] },
        },
        _min: { scheduledAt: true },
      });

      for (const row of firstAppointments) {
        const firstAt = row._min.scheduledAt;
        if (firstAt && firstAt >= start && firstAt <= end) {
          newPatients += 1;
        }
      }
    }

    const totalPatients = patientIdsInPeriod.size;
    const returningPatients = Math.max(0, totalPatients - newPatients);

    const uniqueServed = new Set(
      appointments
        .filter((a) => a.status === "COMPLETED")
        .map((a) => a.patientId),
    ).size;

    let completed = 0;
    let cancelled = 0;
    let pending = 0;
    let missed = 0;

    for (const appointment of appointments) {
      switch (appointment.status) {
        case "COMPLETED":
          completed += 1;
          break;
        case "CANCELLED":
        case "DECLINED":
          cancelled += 1;
          break;
        case "PENDING":
          pending += 1;
          break;
        case "APPROVED":
          if (appointment.scheduledAt.getTime() < now.getTime()) {
            missed += 1;
          } else {
            pending += 1;
          }
          break;
        default:
          break;
      }
    }

    const doctorInCall = {
      OR: [{ callerId: doctorUserId }, { receiverId: doctorUserId }],
    };
    const doctorInChat = {
      OR: [{ senderId: doctorUserId }, { receiverId: doctorUserId }],
    };

    const [grossAgg, refundsAgg, calls, chatMessages] = await Promise.all([
      prisma.payment.aggregate({
        _sum: { amount: true },
        where: {
          paidAt: { gte: start, lte: end },
          status: { in: ["SUCCESS", "REFUNDED"] },
        },
      }),
      prisma.payment.aggregate({
        _sum: { amount: true },
        where: {
          status: "REFUNDED",
          updatedAt: { gte: start, lte: end },
        },
      }),
      prisma.call.findMany({
        where: {
          ...doctorInCall,
          startedAt: { gte: start, lte: end },
        },
        select: {
          type: true,
          status: true,
          answeredAt: true,
          duration: true,
        },
      }),
      // Metadata only — never select message body / clinical text.
      prisma.chatMessage.findMany({
        where: {
          ...doctorInChat,
          createdAt: { gte: start, lte: end },
        },
        select: {
          conversationId: true,
          senderId: true,
          receiverId: true,
          createdAt: true,
          messageType: true,
          isRead: true,
        },
        orderBy: { createdAt: "asc" },
      }),
    ]);

    const gross = roundMoney(grossAgg._sum.amount ?? 0);
    const refunds = roundMoney(refundsAgg._sum.amount ?? 0);
    const fees = 0;
    const net = roundMoney(gross - refunds - fees);

    let audioCalls = 0;
    let videoCalls = 0;
    let answeredCalls = 0;
    let missedCalls = 0;
    let rejectedCalls = 0;
    let totalDurationSeconds = 0;
    let answeredWithDuration = 0;

    for (const call of calls) {
      if (normalizeReportCallType(call.type) === "video") {
        videoCalls += 1;
      } else {
        audioCalls += 1;
      }

      const outcome = classifyCallOutcome(call);
      if (outcome === "answered") {
        answeredCalls += 1;
        if (call.duration != null && Number.isFinite(call.duration)) {
          totalDurationSeconds += Math.max(0, Math.floor(call.duration));
          answeredWithDuration += 1;
        }
      } else if (outcome === "missed") {
        missedCalls += 1;
      } else if (outcome === "rejected") {
        rejectedCalls += 1;
      }
    }

    const averageDurationSeconds =
      answeredWithDuration > 0
        ? Math.round(totalDurationSeconds / answeredWithDuration)
        : 0;

    let messagesSent = 0;
    let messagesReceived = 0;
    const activeConversationIds = new Set<string>();
    const unreadConversationIds = new Set<string>();

    for (const row of chatMessages) {
      if (row.messageType === "call") {
        continue;
      }
      activeConversationIds.add(row.conversationId);
      if (row.senderId === doctorUserId) {
        messagesSent += 1;
      }
      if (row.receiverId === doctorUserId) {
        messagesReceived += 1;
        if (!row.isRead) {
          unreadConversationIds.add(row.conversationId);
        }
      }
    }

    const averageResponseSeconds = computeAverageDoctorResponseSeconds(
      doctorUserId,
      chatMessages,
    );

    const appointmentStats = {
      total: appointments.length,
      completed,
      cancelled,
      pending,
      missed,
    };

    return {
      period: {
        start: start.toISOString(),
        end: end.toISOString(),
      },
      patients: {
        total: totalPatients,
        new: newPatients,
        returning: returningPatients,
        uniqueServed,
      },
      consultations: appointmentStats,
      appointments: appointmentStats,
      revenue: {
        gross,
        refunds,
        fees,
        net,
      },
      calls: {
        total: calls.length,
        audio: audioCalls,
        video: videoCalls,
        answered: answeredCalls,
        missed: missedCalls,
        rejected: rejectedCalls,
        averageDurationSeconds,
        totalDurationSeconds,
      },
      chat: {
        messagesSent,
        messagesReceived,
        activeConversations: activeConversationIds.size,
        unreadConversations: unreadConversationIds.size,
        averageResponseSeconds,
      },
    };
  },

  /**
   * Time-series analytics for charts.
   * Three queries total (payments + appointments + first visits), then bucketing.
   */
  getAnalytics: async (
    doctorUserId: string,
    startDate: string,
    endDate: string,
    granularity: ReportGranularity,
    now: Date = new Date(),
  ): Promise<DoctorReportAnalytics> => {
    await assertDoctorAccess(doctorUserId);

    const { start, end } = parseLocalPeriodBounds(startDate, endDate);
    const buckets = buildSeriesBuckets(start, end, granularity);

    const [payments, appointments, firstVisits] = await Promise.all([
      prisma.payment.findMany({
        where: {
          paidAt: { gte: start, lte: end },
          status: "SUCCESS",
        },
        select: {
          amount: true,
          paidAt: true,
        },
      }),
      prisma.appointment.findMany({
        where: {
          scheduledAt: { gte: start, lte: end },
        },
        select: {
          status: true,
          scheduledAt: true,
        },
      }),
      prisma.appointment.groupBy({
        by: ["patientId"],
        _min: { scheduledAt: true },
      }),
    ]);

    const byKey = new Map<
      string,
      {
        revenue: number;
        newPatients: number;
        completed: number;
        cancelled: number;
        missed: number;
      }
    >();

    for (const bucket of buckets) {
      byKey.set(bucket.key, {
        revenue: 0,
        newPatients: 0,
        completed: 0,
        cancelled: 0,
        missed: 0,
      });
    }

    for (const payment of payments) {
      if (!payment.paidAt) {
        continue;
      }
      const key = bucketKeyForDate(payment.paidAt, granularity);
      const row = byKey.get(key);
      if (!row) {
        continue;
      }
      row.revenue = roundMoney(row.revenue + safeNumber(payment.amount));
    }

    for (const appointment of appointments) {
      const key = bucketKeyForDate(appointment.scheduledAt, granularity);
      const row = byKey.get(key);
      if (!row) {
        continue;
      }
      const kind = classifyConsultationStatus(
        appointment.status,
        appointment.scheduledAt,
        now,
      );
      if (kind === "completed") {
        row.completed += 1;
      } else if (kind === "cancelled") {
        row.cancelled += 1;
      } else if (kind === "missed") {
        row.missed += 1;
      }
    }

    for (const row of firstVisits) {
      const firstAt = row._min.scheduledAt;
      if (!firstAt || firstAt < start || firstAt > end) {
        continue;
      }
      const key = bucketKeyForDate(firstAt, granularity);
      const bucket = byKey.get(key);
      if (!bucket) {
        continue;
      }
      bucket.newPatients += 1;
    }

    const series: DoctorReportSeriesPoint[] = buckets.map((bucket) => {
      const row = byKey.get(bucket.key) ?? {
        revenue: 0,
        newPatients: 0,
        completed: 0,
        cancelled: 0,
        missed: 0,
      };
      return {
        key: bucket.key,
        label: bucket.label,
        start: bucket.start.toISOString(),
        end: bucket.end.toISOString(),
        revenue: roundMoney(row.revenue),
        newPatients: row.newPatients,
        consultations: {
          completed: row.completed,
          cancelled: row.cancelled,
          missed: row.missed,
        },
      };
    });

    return {
      period: {
        start: start.toISOString(),
        end: end.toISOString(),
      },
      granularity,
      series,
    };
  },

  /**
   * Monthly comparison: current range vs previous calendar month.
   * Reuses getReports for both periods — no separate calculation logic.
   */
  getComparison: async (
    doctorUserId: string,
    startDate: string,
    endDate: string,
  ): Promise<DoctorReportComparison> => {
    const previous = previousCalendarMonthRange(startDate, endDate);
    const [currentSummary, previousSummary] = await Promise.all([
      doctorReportService.getReports(doctorUserId, startDate, endDate),
      doctorReportService.getReports(
        doctorUserId,
        previous.startDate,
        previous.endDate,
      ),
    ]);

    return {
      currentPeriod: {
        start: currentSummary.period.start,
        end: currentSummary.period.end,
      },
      previousPeriod: {
        start: previousSummary.period.start,
        end: previousSummary.period.end,
      },
      current: currentSummary,
      previous: previousSummary,
      changes: {
        revenue: metricChange(
          currentSummary.revenue.net,
          previousSummary.revenue.net,
        ),
        patients: metricChange(
          currentSummary.patients.total,
          previousSummary.patients.total,
        ),
        consultations: metricChange(
          currentSummary.consultations.total,
          previousSummary.consultations.total,
        ),
        completed: metricChange(
          currentSummary.consultations.completed,
          previousSummary.consultations.completed,
        ),
        cancelled: metricChange(
          currentSummary.consultations.cancelled,
          previousSummary.consultations.cancelled,
        ),
      },
    };
  },

  /**
   * Jan–Dec breakdown for a year. Each month uses getReports.
   */
  getYearlyBreakdown: async (
    doctorUserId: string,
    year: number,
  ): Promise<DoctorReportYearlyBreakdown> => {
    await assertDoctorAccess(doctorUserId);

    const months = await Promise.all(
      MONTH_LABELS.map(async (label, monthIndex0) => {
        const range = monthDateRange(year, monthIndex0);
        const summary = await doctorReportService.getReports(
          doctorUserId,
          range.startDate,
          range.endDate,
        );
        return {
          month: monthIndex0 + 1,
          label,
          startDate: range.startDate,
          endDate: range.endDate,
          patients: summary.patients.total,
          consultations: summary.consultations.total,
          revenue: summary.revenue.net,
          completed: summary.consultations.completed,
          cancelled: summary.consultations.cancelled,
          audioCalls: summary.calls.audio,
          videoCalls: summary.calls.video,
        } satisfies DoctorReportYearMonthRow;
      }),
    );

    return { year, months };
  },
};
