import { Request, Response } from "express";
import PDFDocument from "pdfkit";
import { paymentService } from "../services/paymentService";

export const paymentController = {
  getMyPayments: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.getMyPayments(req.user!.id);

      return res.status(200).json({
        success: true,
        message: "Payments retrieved.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },
  initiate: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.initiatePayment(
        req.user!.id,
        req.body,
      );

      return res.status(201).json({
        success: true,
        message:
          result.message ??
          "Payment initiated. Approve the Hormuud USSD prompt on your phone.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getStatus: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.getPaymentStatus(
        req.params.reference as string,
        req.user!.id,
      );

      return res.status(200).json({
        success: true,
        message: "Payment status retrieved.",
        data: result,
      });
    } catch (error: any) {
      const message = error.message as string;
      const status =
        message === "Access denied."
          ? 403
          : message === "Payment not found."
            ? 404
            : 400;
      return res.status(status).json({
        success: false,
        message,
      });
    }
  },

  /** @deprecated Legacy OTP confirm for older app builds. */
  confirm: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.confirmPayment(req.body);

      return res.status(200).json({
        success: true,
        message: "Payment processed.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  webhook: async (req: Request, res: Response) => {
    try {
      const rawBody = req.rawBody;
      if (!rawBody || rawBody.length === 0) {
        return res.status(400).json({
          received: true,
          accepted: false,
          reason: "missing_raw_body",
        });
      }

      const result = await paymentService.handleWaafiWebhook({
        headers: {
          timestamp: req.header("X-Webhook-Timestamp") || undefined,
          eventId: req.header("X-Webhook-Event-Id") || undefined,
          signature: req.header("X-Webhook-Signature") || undefined,
          signatureAlg: req.header("X-Webhook-Signature-Alg") || undefined,
        },
        rawBody,
        body: (req.body || {}) as Record<string, unknown>,
      });

      // Waafi expects 2xx quickly. Reject unauthenticated with 401 so retries
      // are not treated as successful delivery of a forged event.
      const reason =
        "reason" in result && typeof result.reason === "string"
          ? result.reason
          : undefined;
      const authFailReasons = new Set([
        "Invalid webhook signature.",
        "Missing webhook signature headers or secret.",
        "Webhook timestamp outside allowed window.",
        "Invalid webhook timestamp.",
        "unsupported_signature_alg",
        "webhook_not_configured",
      ]);
      if (result.accepted === false && reason && authFailReasons.has(reason)) {
        return res.status(401).json(result);
      }

      return res.status(200).json(result);
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getReceipt: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.getReceipt(
        req.params.appointmentId as string,
        req.user!.id,
      );

      return res.status(200).json({
        success: true,
        message: "Receipt retrieved.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getReceiptPdf: async (req: Request, res: Response) => {
    try {
      const appointmentId = req.params.appointmentId as string;
      const payment = await paymentService.getReceipt(
        appointmentId,
        req.user!.id,
      );

      if (payment.status !== "SUCCESS") {
        return res.status(400).json({
          success: false,
          message: "Only successful payments have a receipt.",
        });
      }

      const doc = new PDFDocument({ size: "A4", margin: 50 });

      res.setHeader("Content-Type", "application/pdf");
      res.setHeader(
        "Content-Disposition",
        `attachment; filename="receipt-${appointmentId}.pdf"`,
      );

      doc.pipe(res);

      doc
        .fontSize(22)
        .font("Helvetica-Bold")
        .fillColor("#1e2b3c")
        .text("Dr. Xaadle — Payment Receipt", { align: "center" });
      doc.moveDown(0.4);
      doc
        .fontSize(10)
        .font("Helvetica")
        .fillColor("#6b7280")
        .text(
          `Patient: ${payment.patient.fullName}   |   Phone: ${payment.patient.phone ?? "—"}`,
          { align: "center" },
        );

      doc.moveDown(0.8);
      doc.moveTo(50, doc.y).lineTo(545, doc.y).strokeColor("#dddddd").stroke();
      doc.moveDown(0.8);

      const row = (label: string, value: string) => {
        doc
          .fontSize(11)
          .font("Helvetica-Bold")
          .fillColor("#1e2b3c")
          .text(label, { continued: true, width: 200 });
        doc.font("Helvetica").fillColor("#374151").text(value);
        doc.moveDown(0.4);
      };

      row("Reference:", payment.reference);
      if (payment.appointment.queueNumber != null) {
        row("Queue number:", String(payment.appointment.queueNumber));
      }
      row("Consultation date:", new Date(payment.appointment.scheduledAt).toLocaleString());
      row("Payment method:", payment.method === "EVC_PLUS" ? "EVC Plus" : "E-Dahab");
      row("Phone:", payment.phone);
      if (payment.transactionId) {
        row("Transaction ID:", payment.transactionId);
      }
      row("Paid at:", payment.paidAt ? new Date(payment.paidAt).toLocaleString() : "—");

      doc.moveDown(0.8);
      doc.moveTo(50, doc.y).lineTo(545, doc.y).strokeColor("#dddddd").stroke();
      doc.moveDown(0.8);

      doc
        .fontSize(13)
        .font("Helvetica-Bold")
        .fillColor("#1e2b3c")
        .text("Consultation fee", { continued: true, width: 300 });
      doc
        .fontSize(16)
        .font("Helvetica-Bold")
        .fillColor("#3fb489")
        .text(`$${Number(payment.amount).toFixed(2)}`);

      doc.moveDown(1.5);
      doc
        .fontSize(9)
        .fillColor("#9aa4b2")
        .text("Generated by Dr. Xaadle", { align: "center" });

      doc.end();
    } catch (error: any) {
      if (!res.headersSent) {
        res.status(404).json({ success: false, message: error.message });
      }
    }
  },

  refund: async (req: Request, res: Response) => {
    try {
      const result = await paymentService.refundPayment(
        req.params.appointmentId as string,
      );

      return res.status(200).json({
        success: true,
        message: "Payment refunded.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },
};
