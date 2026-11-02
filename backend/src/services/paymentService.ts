import { z } from 'zod';
import prisma from '../config/prisma';
import { env } from '../config/env';
import { PaymentMethod } from '../generated/prisma/enums';
import { sendPushNotification, FcmTitles } from '../lib/fcm';
import {
  sendNewAppointmentEmail,
} from '../lib/email';
import { createNotification } from './notificationService';
import { getIO } from '../config/socket';
import { userRoom } from '../socket/roomUtils';
import { emitRealtimeNotification } from '../lib/realtimeNotification';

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
  amount: z.number().positive().optional(),
});

export type InitiatePaymentInput = z.infer<typeof InitiatePaymentSchema>;
export type ConfirmPaymentInput = z.infer<typeof ConfirmPaymentSchema>;
export type WebhookInput = z.infer<typeof WebhookSchema>;

const DEFAULT_CONSULTATION_FEE = 5.0;

async function resolveConsultationFee(): Promise<number> {
  const profile = await prisma.doctorProfile.findFirst({
    select: { consultationFee: true },
  });
  const fee = profile?.consultationFee;
  return typeof fee === 'number' && fee > 0 ? fee : DEFAULT_CONSULTATION_FEE;
}

function allowMockPayment(): boolean {
  return env.NODE_ENV !== 'production';
}

async function markAppointmentPaidAfterSuccess(appointmentId: string, amount: number) {
  const appt = await prisma.appointment.update({
    where: { id: appointmentId },
    data: {
      status: 'PENDING',
      reservationExpiresAt: null,
    },
    include: {
      patient: { select: { id: true, fullName: true, fcmToken: true } },
    },
  });

  if (appt.patient.fcmToken) {
    sendPushNotification({
      token: appt.patient.fcmToken,
      title: FcmTitles.PAYMENT_CONFIRMED,
      body: `Payment of $${amount.toFixed(2)} confirmed! Waiting for doctor approval.`,
      data: { appointmentId, type: 'PAYMENT_CONFIRMED' },
    });
  }

  const patientNotification = await createNotification({
    userId: appt.patient.id,
    appointmentId,
    title: FcmTitles.PAYMENT_CONFIRMED,
    body: `Payment of $${amount.toFixed(2)} confirmed! Waiting for doctor approval.`,
  });

  try {
    getIO().to(userRoom(appt.patient.id)).emit('payment:confirmed', {
      appointmentId,
    });
  } catch (_) {}

  emitRealtimeNotification({
    id: patientNotification.id,
    userId: appt.patient.id,
    appointmentId,
    title: patientNotification.title,
    body: patientNotification.body,
    type: 'PAYMENT_CONFIRMED',
    createdAt: patientNotification.createdAt.toISOString(),
  });

  // Notify doctor only after payment succeeds.
  (async () => {
    try {
      const doctor = await prisma.user.findFirst({
        where: { role: 'DOCTOR' },
        select: { id: true, email: true, fcmToken: true },
      });
      if (!doctor) return;

      const scheduledStr = new Date(appt.scheduledAt).toLocaleString();
      const patientName = appt.patient.fullName;

      if (doctor.fcmToken) {
        sendPushNotification({
          token: doctor.fcmToken,
          title: FcmTitles.NEW_APPOINTMENT,
          body: `New paid appointment from ${patientName} on ${scheduledStr}`,
          data: { appointmentId, type: 'NEW_APPOINTMENT' },
        });
      }

      const doctorNotification = await createNotification({
        userId: doctor.id,
        appointmentId,
        title: FcmTitles.NEW_APPOINTMENT,
        body: `New paid appointment from ${patientName} on ${scheduledStr}`,
      });

      if (doctor.email) {
        await sendNewAppointmentEmail(doctor.email, patientName, scheduledStr);
      }

      try {
        getIO().to(userRoom(doctor.id)).emit('appointment:new', {
          appointmentId,
          patientName,
          scheduledAt: appt.scheduledAt.toISOString(),
        });
      } catch (_) {}

      emitRealtimeNotification({
        id: doctorNotification.id,
        userId: doctor.id,
        appointmentId,
        title: doctorNotification.title,
        body: doctorNotification.body,
        type: 'NEW_APPOINTMENT',
        createdAt: doctorNotification.createdAt.toISOString(),
        data: {
          patientName,
          scheduledAt: appt.scheduledAt.toISOString(),
        },
      });
    } catch (err) {
      console.error('Doctor notification failed after payment:', err);
    }
  })();

  return appt;
}

export const paymentService = {
  initiatePayment: async (patientId: string, data: InitiatePaymentInput) => {
    const appt = await prisma.appointment.findUnique({
      where: { id: data.appointmentId },
    });
    if (!appt) throw new Error('Appointment not found.');
    if (appt.patientId !== patientId) throw new Error('Not your appointment.');
    if (appt.status !== 'PENDING_PAYMENT') {
      throw new Error('Appointment is not awaiting payment.');
    }
    if (
      appt.reservationExpiresAt &&
      appt.reservationExpiresAt.getTime() <= Date.now()
    ) {
      throw new Error('Reservation expired. Please select a new time slot.');
    }

    const existing = await prisma.payment.findUnique({
      where: { appointmentId: data.appointmentId },
    });
    if (existing?.status === 'SUCCESS') {
      throw new Error('Payment already completed.');
    }

    const fee = await resolveConsultationFee();

    const payment = await prisma.payment.upsert({
      where: { appointmentId: data.appointmentId },
      create: {
        appointmentId: data.appointmentId,
        patientId,
        amount: fee,
        method: data.method,
        phone: data.phone,
        status: 'PENDING',
      },
      update: {
        method: data.method,
        phone: data.phone,
        amount: fee,
        status: 'PENDING',
      },
    });

    /**
     * ── PAYMENT GATEWAY INTEGRATION POINT ──────────────────────────────────
     * Real Hormuud EVC+ / Somtel E-Dahab calls go here.
     * Until configured, production confirm stays blocked.
     * ───────────────────────────────────────────────────────────────────────
     */

    return {
      reference: payment.reference,
      amount: fee,
      method: data.method,
      phone: data.phone,
      appointmentId: data.appointmentId,
      reservationExpiresAt: appt.reservationExpiresAt,
      mockAllowed: allowMockPayment(),
      message: allowMockPayment()
        ? `OTP sent to ${data.phone}. Enter it to confirm your payment.`
        : 'Payment provider is not configured for production. Contact support.',
    };
  },

  confirmPayment: async (data: ConfirmPaymentInput) => {
    const payment = await prisma.payment.findUnique({
      where: { reference: data.reference },
      include: {
        patient: { select: { id: true, fcmToken: true } },
        appointment: true,
      },
    });

    if (!payment) throw new Error('Payment not found.');
    if (payment.status === 'SUCCESS') {
      return payment;
    }

    if (payment.appointment.status !== 'PENDING_PAYMENT') {
      throw new Error('Appointment is not awaiting payment.');
    }
    if (
      payment.appointment.reservationExpiresAt &&
      payment.appointment.reservationExpiresAt.getTime() <= Date.now()
    ) {
      throw new Error('Reservation expired. Please select a new time slot.');
    }

    if (!allowMockPayment()) {
      throw new Error(
        'Payment confirmation is unavailable until a live payment provider is configured.',
      );
    }

    /**
     * Dev-only mock: any OTP length ≥ 4 succeeds.
     * Production must never reach this path.
     */
    const otpValid = data.otp.length >= 4;
    if (!otpValid) {
      const failed = await prisma.payment.update({
        where: { reference: data.reference },
        data: { status: 'FAILED' },
      });
      return failed;
    }

    const expectedFee = await resolveConsultationFee();
    if (Math.abs(Number(payment.amount) - expectedFee) > 0.001) {
      throw new Error('Payment amount does not match consultation fee.');
    }

    const updated = await prisma.payment.update({
      where: { reference: data.reference },
      data: {
        status: 'SUCCESS',
        transactionId: `TXN-DEV-${Date.now()}`,
        paidAt: new Date(),
      },
    });

    await markAppointmentPaidAfterSuccess(
      payment.appointmentId,
      Number(payment.amount),
    );

    return updated;
  },

  handleWebhook: async (data: WebhookInput) => {
    // Real provider webhooks must validate signatures before this runs.
    // Without a configured provider secret, reject SUCCESS in production.
    if (!allowMockPayment() && data.status === 'SUCCESS') {
      console.warn('Webhook SUCCESS rejected: payment provider not configured.');
      return { received: true, accepted: false };
    }

    const payment = await prisma.payment.findUnique({
      where: { reference: data.reference },
      include: {
        appointment: true,
      },
    });

    if (!payment) {
      console.warn(`Webhook: unknown reference ${data.reference}`);
      return { received: true, accepted: false };
    }

    // Idempotent: already SUCCESS → no-op.
    if (payment.status === 'SUCCESS') {
      return { received: true, accepted: true, duplicate: true };
    }

    if (data.status === 'SUCCESS') {
      const expectedFee = await resolveConsultationFee();
      if (
        data.amount != null &&
        Math.abs(Number(data.amount) - expectedFee) > 0.001
      ) {
        console.warn(
          `Webhook amount mismatch for ${data.reference}: got ${data.amount}, expected ${expectedFee}`,
        );
        return { received: true, accepted: false };
      }
      if (Math.abs(Number(payment.amount) - expectedFee) > 0.001) {
        console.warn(`Stored payment amount mismatch for ${data.reference}`);
        return { received: true, accepted: false };
      }

      await prisma.payment.update({
        where: { reference: data.reference },
        data: {
          status: 'SUCCESS',
          transactionId: data.transactionId,
          paidAt: new Date(),
        },
      });

      if (payment.appointment.status === 'PENDING_PAYMENT') {
        await markAppointmentPaidAfterSuccess(
          payment.appointmentId,
          Number(payment.amount),
        );
      }

      return { received: true, accepted: true };
    }

    await prisma.payment.update({
      where: { reference: data.reference },
      data: {
        status: 'FAILED',
        transactionId: data.transactionId,
      },
    });

    return { received: true, accepted: true };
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
