import { z } from 'zod';
import prisma from '../config/prisma';
import { PaymentMethod } from '../generated/prisma/enums';
import { sendPushNotification, FcmTitles } from '../lib/fcm';
import { createNotification } from './notificationService';
import { getIO } from '../config/socket';
import { userRoom } from '../socket/roomUtils';

export const InitiatePaymentSchema = z.object({
  appointmentId: z.string().cuid(),
  method: z.nativeEnum(PaymentMethod),
  phone: z.string().min(8).max(20),
});

export const ConfirmPaymentSchema = z.object({
  reference: z.string().min(1),
  otp: z.string().min(4).max(8),
});

export const WebhookSchema = z.object({
  reference: z.string().min(1),
  transactionId: z.string().min(1),
  status: z.enum(['SUCCESS', 'FAILED']),
});

export type InitiatePaymentInput = z.infer<typeof InitiatePaymentSchema>;
export type ConfirmPaymentInput = z.infer<typeof ConfirmPaymentSchema>;
export type WebhookInput = z.infer<typeof WebhookSchema>;

const CONSULTATION_FEE = 5.0;

export const paymentService = {
  initiatePayment: async (patientId: string, data: InitiatePaymentInput) => {
    const appt = await prisma.appointment.findUnique({
      where: { id: data.appointmentId },
    });
    if (!appt) throw new Error('Appointment not found.');
    if (appt.patientId !== patientId) throw new Error('Not your appointment.');
    if (appt.status !== 'PENDING') {
      throw new Error('Appointment is not in pending state.');
    }

    const existing = await prisma.payment.findUnique({
      where: { appointmentId: data.appointmentId },
    });
    if (existing?.status === 'SUCCESS') {
      throw new Error('Payment already completed.');
    }

    const payment = await prisma.payment.upsert({
      where: { appointmentId: data.appointmentId },
      create: {
        appointmentId: data.appointmentId,
        patientId,
        amount: CONSULTATION_FEE,
        method: data.method,
        phone: data.phone,
        status: 'PENDING',
      },
      update: {
        method: data.method,
        phone: data.phone,
        status: 'PENDING',
      },
    });

    /**
     * ── PAYMENT GATEWAY INTEGRATION POINT ──────────────────────────────────
     *
     * Hormuud EVC+:
     *   POST https://api.hormuud.com/api/EvcPlus/cashIn
     *   Body: { phoneNumber: data.phone, amount: CONSULTATION_FEE, description: 'Dr Xaadle' }
     *   Response: { sessionId, status }
     *   Store sessionId to verify OTP later.
     *
     * Somtel E-Dahab:
     *   POST https://api.somtel.com/edahab/payment
     *   Body: { phone: data.phone, amount: CONSULTATION_FEE, reference: payment.reference }
     *   Response: { transactionRef, status }
     *
     * Both gateways send OTP to data.phone.
     * Patient submits OTP to POST /api/payments/confirm.
     * ───────────────────────────────────────────────────────────────────────
     */

    return {
      reference: payment.reference,
      amount: CONSULTATION_FEE,
      method: data.method,
      phone: data.phone,
      message: `OTP sent to ${data.phone}. Enter it to confirm your payment.`,
    };
  },

  confirmPayment: async (data: ConfirmPaymentInput) => {
    const payment = await prisma.payment.findUnique({
      where: { reference: data.reference },
      include: {
        patient: { select: { id: true, fcmToken: true } },
      },
    });

    if (!payment) throw new Error('Payment not found.');
    if (payment.status === 'SUCCESS') {
      throw new Error('Payment already confirmed.');
    }

    /**
     * ── OTP VERIFICATION INTEGRATION POINT ─────────────────────────────────
     *
     * Hormuud EVC+:
     *   POST https://api.hormuud.com/api/EvcPlus/verifyOtp
     *   Body: { sessionId: <stored sessionId>, otp: data.otp }
     *
     * Somtel E-Dahab:
     *   POST https://api.somtel.com/edahab/verify
     *   Body: { transactionRef: <stored ref>, otp: data.otp }
     *
     * Replace the mock below with the real gateway response.
     * ───────────────────────────────────────────────────────────────────────
     */
    const otpValid = data.otp.length >= 4; // Mock — replace with real call
    const newStatus = otpValid ? 'SUCCESS' : 'FAILED';

    const updated = await prisma.payment.update({
      where: { reference: data.reference },
      data: {
        status: newStatus,
        transactionId: otpValid ? `TXN-${Date.now()}` : undefined,
        paidAt: otpValid ? new Date() : undefined,
      },
    });

    if (otpValid) {
      if (payment.patient.fcmToken) {
        sendPushNotification({
          token: payment.patient.fcmToken,
          title: FcmTitles.PAYMENT_CONFIRMED,
          body: `Payment of $${CONSULTATION_FEE} confirmed! Waiting for doctor approval.`,
          data: { appointmentId: payment.appointmentId, type: 'PAYMENT_CONFIRMED' },
        });
      }

      createNotification({
        userId: payment.patient.id,
        appointmentId: payment.appointmentId,
        title: FcmTitles.PAYMENT_CONFIRMED,
        body: `Payment of $${CONSULTATION_FEE} confirmed! Waiting for doctor approval.`,
      });

      try {
        getIO().to(userRoom(payment.patient.id)).emit('payment:confirmed', {
          appointmentId: payment.appointmentId,
        });
      } catch (_) {}
    }

    return updated;
  },

  handleWebhook: async (data: WebhookInput) => {
    const payment = await prisma.payment.findUnique({
      where: { reference: data.reference },
      include: {
        patient: { select: { id: true, fcmToken: true } },
      },
    });

    if (!payment) {
      console.warn(`Webhook: unknown reference ${data.reference}`);
      return { received: true };
    }

    await prisma.payment.update({
      where: { reference: data.reference },
      data: {
        status: data.status,
        transactionId: data.transactionId,
        paidAt: data.status === 'SUCCESS' ? new Date() : undefined,
      },
    });

    if (data.status === 'SUCCESS') {
      if (payment.patient.fcmToken) {
        sendPushNotification({
          token: payment.patient.fcmToken,
          title: FcmTitles.PAYMENT_CONFIRMED,
          body: 'Payment confirmed! Waiting for doctor approval.',
          data: { type: 'PAYMENT_CONFIRMED' },
        });
      }

      createNotification({
        userId: payment.patient.id,
        appointmentId: payment.appointmentId,
        title: FcmTitles.PAYMENT_CONFIRMED,
        body: 'Payment confirmed! Waiting for doctor approval.',
      });

      try {
        getIO().to(userRoom(payment.patient.id)).emit('payment:confirmed', {
          appointmentId: payment.appointmentId,
        });
      } catch (_) {}
    }

    return { received: true };
  },

  getMyPayments: async (patientId: string) => {
    return prisma.payment.findMany({
      where: { patientId },
      include: {
        appointment: { select: { scheduledAt: true, symptoms: true, status: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
  },

  getReceipt: async (appointmentId: string, requesterId: string) => {
    const payment = await prisma.payment.findUnique({
      where: { appointmentId },
      include: {
        appointment: { select: { scheduledAt: true, status: true } },
        patient: { select: { fullName: true, phone: true } },
      },
    });

    if (!payment) throw new Error('Receipt not found.');
    if (payment.patientId !== requesterId) throw new Error('Access denied.');

    return payment;
  },

  refundPayment: async (
    appointmentId: string,
    options?: { skipNotification?: boolean },
  ) => {
    const payment = await prisma.payment.findUnique({
      where: { appointmentId },
      include: {
        patient: { select: { id: true, fcmToken: true } },
      },
    });

    if (!payment) throw new Error('Payment not found.');
    if (payment.status !== 'SUCCESS') {
      throw new Error('Only successful payments can be refunded.');
    }

    /**
     * ── REFUND GATEWAY INTEGRATION POINT ───────────────────────────────────
     *
     * Hormuud EVC+:
     *   POST https://api.hormuud.com/api/EvcPlus/reversal
     *   Body: { transactionId: payment.transactionId, amount: payment.amount }
     *
     * Somtel E-Dahab:
     *   POST https://api.somtel.com/edahab/refund
     *   Body: { transactionRef: payment.reference, amount: payment.amount }
     *
     * ───────────────────────────────────────────────────────────────────────
     */

    const updated = await prisma.payment.update({
      where: { appointmentId },
      data: { status: 'REFUNDED' },
    });

    if (!options?.skipNotification) {
      if (payment.patient.fcmToken) {
        sendPushNotification({
          token: payment.patient.fcmToken,
          title: FcmTitles.PAYMENT_REFUNDED,
          body: `Your payment of $${payment.amount} has been refunded.`,
          data: { appointmentId, type: 'PAYMENT_REFUNDED' },
        });
      }

      createNotification({
        userId: payment.patient.id,
        appointmentId,
        title: FcmTitles.PAYMENT_REFUNDED,
        body: `Your payment of $${payment.amount} has been refunded.`,
      });

      try {
        getIO().to(userRoom(payment.patient.id)).emit('payment:refunded', { appointmentId });
      } catch (_) {}
    }

    return updated;
  },
};