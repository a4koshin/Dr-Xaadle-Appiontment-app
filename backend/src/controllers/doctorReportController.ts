import { Request, Response } from "express";
import PDFDocument from "pdfkit";
import {
  doctorReportService,
  buildReportCsv,
  type ReportGranularity,
  type DoctorReportsSummary,
} from "../services/doctorReportService";

function writeSummaryPdf(doc: PDFKit.PDFDocument, summary: DoctorReportsSummary) {
  doc.fontSize(22).font("Helvetica-Bold").text("Dr Xaadle Doctor Report");
  doc.moveDown(0.5);
  doc.fontSize(11).font("Helvetica");
  doc.text(`Period: ${summary.period.start} → ${summary.period.end}`);
  doc.moveDown();

  const section = (title: string, rows: Array<[string, string | number]>) => {
    doc.fontSize(14).font("Helvetica-Bold").text(title);
    doc.moveDown(0.3);
    doc.fontSize(11).font("Helvetica");
    for (const [label, value] of rows) {
      doc.text(`${label}: ${value}`);
    }
    doc.moveDown();
  };

  section("Patients", [
    ["Total", summary.patients.total],
    ["New", summary.patients.new],
    ["Returning", summary.patients.returning],
    ["Unique served", summary.patients.uniqueServed],
  ]);

  section("Consultations", [
    ["Total", summary.consultations.total],
    ["Completed", summary.consultations.completed],
    ["Pending", summary.consultations.pending],
    ["Cancelled", summary.consultations.cancelled],
    ["Missed", summary.consultations.missed],
  ]);

  section("Appointments", [
    ["Total", summary.appointments.total],
    ["Completed", summary.appointments.completed],
    ["Pending", summary.appointments.pending],
    ["Cancelled", summary.appointments.cancelled],
    ["Missed", summary.appointments.missed],
  ]);

  section("Revenue", [
    ["Gross", summary.revenue.gross],
    ["Refunds", summary.revenue.refunds],
    ["Fees", summary.revenue.fees],
    ["Net", summary.revenue.net],
  ]);

  section("Calls", [
    ["Total", summary.calls.total],
    ["Audio", summary.calls.audio],
    ["Video", summary.calls.video],
    ["Answered", summary.calls.answered],
    ["Missed", summary.calls.missed],
    ["Rejected", summary.calls.rejected],
    ["Average duration (sec)", summary.calls.averageDurationSeconds],
    ["Total duration (sec)", summary.calls.totalDurationSeconds],
  ]);

  section("Summary", [
    ["Net revenue", summary.revenue.net],
    ["Patients", summary.patients.total],
    ["Consultations", summary.consultations.total],
    ["Completed", summary.consultations.completed],
    ["Calls", summary.calls.total],
    ["Chat messages sent", summary.chat.messagesSent],
    ["Chat messages received", summary.chat.messagesReceived],
  ]);

  doc
    .fontSize(9)
    .fillColor("#666666")
    .text(
      "This export contains aggregate practice metrics only. It does not include patient medical information, message contents, diagnoses, or prescriptions.",
      { align: "left" },
    );
}

export const doctorReportController = {
  getReports: async (req: Request, res: Response) => {
    try {
      const startDate = String(req.query.startDate ?? "");
      const endDate = String(req.query.endDate ?? "");

      const result = await doctorReportService.getReports(
        req.user!.id,
        startDate,
        endDate,
      );

      return res.status(200).json({
        success: true,
        message: "Doctor reports retrieved.",
        data: result,
      });
    } catch (error: any) {
      const message = error?.message ?? "Unable to load reports.";
      const status = message.startsWith("Forbidden") ? 403 : 400;

      return res.status(status).json({
        success: false,
        message,
      });
    }
  },

  getAnalytics: async (req: Request, res: Response) => {
    try {
      const startDate = String(req.query.startDate ?? "");
      const endDate = String(req.query.endDate ?? "");
      const granularity = String(
        req.query.granularity ?? "daily",
      ) as ReportGranularity;

      const result = await doctorReportService.getAnalytics(
        req.user!.id,
        startDate,
        endDate,
        granularity,
      );

      return res.status(200).json({
        success: true,
        message: "Doctor report analytics retrieved.",
        data: result,
      });
    } catch (error: any) {
      const message = error?.message ?? "Unable to load analytics.";
      const status = message.startsWith("Forbidden") ? 403 : 400;

      return res.status(status).json({
        success: false,
        message,
      });
    }
  },

  getComparison: async (req: Request, res: Response) => {
    try {
      const startDate = String(req.query.startDate ?? "");
      const endDate = String(req.query.endDate ?? "");

      const result = await doctorReportService.getComparison(
        req.user!.id,
        startDate,
        endDate,
      );

      return res.status(200).json({
        success: true,
        message: "Doctor report comparison retrieved.",
        data: result,
      });
    } catch (error: any) {
      const message = error?.message ?? "Unable to load comparison.";
      const status = message.startsWith("Forbidden") ? 403 : 400;

      return res.status(status).json({
        success: false,
        message,
      });
    }
  },

  getYearlyBreakdown: async (req: Request, res: Response) => {
    try {
      const year = Number(req.query.year);

      const result = await doctorReportService.getYearlyBreakdown(
        req.user!.id,
        year,
      );

      return res.status(200).json({
        success: true,
        message: "Doctor yearly report retrieved.",
        data: result,
      });
    } catch (error: any) {
      const message = error?.message ?? "Unable to load yearly report.";
      const status = message.startsWith("Forbidden") ? 403 : 400;

      return res.status(status).json({
        success: false,
        message,
      });
    }
  },

  exportReport: async (req: Request, res: Response) => {
    try {
      const startDate = String(req.query.startDate ?? "");
      const endDate = String(req.query.endDate ?? "");
      const format = String(req.query.format ?? "pdf");

      // Same service path as the dashboard — authenticated doctor only.
      const summary = await doctorReportService.getReports(
        req.user!.id,
        startDate,
        endDate,
      );

      const stamp = `${startDate}_to_${endDate}`;

      if (format === "csv") {
        const csv = buildReportCsv(summary);
        res.setHeader("Content-Type", "text/csv; charset=utf-8");
        res.setHeader(
          "Content-Disposition",
          `attachment; filename="dr-xaadle-report-${stamp}.csv"`,
        );
        return res.status(200).send(csv);
      }

      const doc = new PDFDocument({ size: "A4", margin: 50 });
      res.setHeader("Content-Type", "application/pdf");
      res.setHeader(
        "Content-Disposition",
        `attachment; filename="dr-xaadle-report-${stamp}.pdf"`,
      );
      doc.pipe(res);
      writeSummaryPdf(doc, summary);
      doc.end();
      return undefined;
    } catch (error: any) {
      const message = error?.message ?? "Unable to export report.";
      const status = message.startsWith("Forbidden") ? 403 : 400;

      if (!res.headersSent) {
        return res.status(status).json({
          success: false,
          message,
        });
      }
      return undefined;
    }
  },
};
