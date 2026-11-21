import { z } from 'zod';
import { randomUUID } from 'crypto';
import prisma from '../config/prisma';
import {
  allowDevPaymentSimulation,
  env,
  isWaafiDirectApiConfigured,
  isWaafiHppInquiryConfigured,
  isWaafiWebhookConfigured,
} from '../config/env';
import { PaymentMethod } from '../generated/prisma/enums';
import { sendPushNotification, FcmTitles } from '../lib/fcm';
import { sendNewAppointmentEmail } from '../lib/email';
import { createNotification } from './notificationService';
import { getIO } from '../config/socket';
import { userRoom } from '../socket/roomUtils';
import { emitRealtimeNotification } from '../lib/realtimeNotification';
import { normalizePhone } from '../lib/phone';
import {
  inquiryLooksApproved,
  inquiryLooksFailed,
  verifyWaafiWebhookSignature,
  waafiGetTranInfo,
  waafiPurchase,
  waafiReversal,
} from '../lib/waafi';

export const InitiatePaymentSchema = z.object({
  appointmentId: z.string().cuid(),
  method: z.nativeEnum(PaymentMethod),
  phone: z.string().min(8).max(20),
});

/** @deprecated Legacy OTP confirm — kept for older app builds only. New EVC flow must not use this. */
export const ConfirmPaymentSchema = z.object({
  reference: z.string().min(1),
  otp: z.string().min(4).max(8),
});

/** Legacy body schema — real Waafi webhooks use a different payload + HMAC headers. */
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
/** Dev-only delay before simulating Hormuud USSD approval (no client OTP). */
const DEV_PROVIDER_APPROVAL_MS = 2500;

async function resolveConsultationFee(): Promise<number> {
  const profile = await prisma.doctorProfile.findFirst({
    select: { consultationFee: true },
  });
  const fee = profile?.consultationFee;
  return typeof fee === 'number' && fee > 0 ? fee : DEFAULT_CONSULTATION_FEE;
}

function toSafePaymentStatus(payment: {
  id: string;
  reference: string;
  appointmentId: string;
  status: string;
  amount: unknown;
  method: string;
  phone: string;
  transactionId: string | null;
  paidAt: Date | null;
  updatedAt: Date;
}) {
  return {
    id: payment.id,
    reference: payment.reference,
    appointmentId: payment.appointmentId,
    status: payment.status,
    amount: Number(payment.amount),
    method: payment.method,
    phone: payment.phone,
    transactionId: payment.transactionId,
    paidAt: payment.paidAt,
    updatedAt: payment.updatedAt,
  };
}

async function markAppointmentPaidAfterSuccess(
  appointmentId: string,
  amount: number,
) {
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

/**
 * Applies a verified provider outcome (webhook / purchase APPROVED / inquiry).
 * Never called from a client "I succeeded" claim.
 */
async function applyVerifiedProviderResult(input: {
  reference: string;
  status: 'SUCCESS' | 'FAILED';
  transactionId: string;
  amount?: number;
  currency?: string;
  issuerTransactionId?: string;
  providerState?: string;
}): Promise<{ accepted: boolean; duplicate?: boolean; reason?: string }> {
  const payment = await prisma.payment.findUnique({
    where: { reference: input.reference },
    include: { appointment: true },
  });

  if (!payment) {
    return { accepted: false, reason: 'unknown_reference' };
  }

  if (payment.status === 'SUCCESS') {
    return { accepted: true, duplicate: true };
  }

  if (payment.status === 'REFUNDED') {
    return { accepted: false, reason: 'already_refunded' };
  }

  if (input.status === 'FAILED') {
    if (payment.status === 'FAILED') {
      return { accepted: true, duplicate: true };
    }
    await prisma.payment.update({
      where: { reference: input.reference },
      data: {
        status: 'FAILED',
        transactionId: input.transactionId,
        issuerTransactionId: input.issuerTransactionId,
        providerState: input.providerState || 'FAILED',
      },
    });
    return { accepted: true };
  }

  const expectedFee = await resolveConsultationFee();
  if (
    input.amount != null &&
    Math.abs(Number(input.amount) - expectedFee) > 0.001
  ) {
    return { accepted: false, reason: 'amount_mismatch' };
  }
  if (Math.abs(Number(payment.amount) - expectedFee) > 0.001) {
    return { accepted: false, reason: 'stored_amount_mismatch' };
  }
  if (
    input.currency &&
    payment.currency &&
    input.currency.toUpperCase() !== payment.currency.toUpperCase()
  ) {
    return { accepted: false, reason: 'currency_mismatch' };
  }

  await prisma.payment.update({
    where: { reference: input.reference },
    data: {
      status: 'SUCCESS',
      transactionId: input.transactionId,
      issuerTransactionId: input.issuerTransactionId,
      providerState: input.providerState || 'APPROVED',
      paidAt: new Date(),
    },
  });

  if (payment.appointment.status === 'PENDING_PAYMENT') {
    await markAppointmentPaidAfterSuccess(
      payment.appointmentId,
      Number(payment.amount),
    );
  }

  return { accepted: true };
}

/**
 * Dev-only: simulate Hormuud approving the USSD charge without any client OTP.
 * Never runs in production, and never when real Waafi credentials are configured.
 */
function scheduleDevProviderApproval(reference: string): void {
  if (!allowDevPaymentSimulation()) {
    return;
  }

  setTimeout(() => {
    void applyVerifiedProviderResult({
      reference,
      status: 'SUCCESS',
      transactionId: `TXN-DEV-${Date.now()}`,
      providerState: 'DEV_SIMULATED',
    }).catch((err) => {
      console.error('[Payment] Dev provider simulation failed:', err);
    });
  }, DEV_PROVIDER_APPROVAL_MS);
}

async function reconcilePendingWithInquiry(reference: string): Promise<void> {
  if (!isWaafiHppInquiryConfigured()) return;

  const payment = await prisma.payment.findUnique({
    where: { reference },
  });
  if (!payment || payment.status !== 'PENDING') return;

  const inquiry = await waafiGetTranInfo({
    referenceId: payment.reference,
    transactionId: payment.transactionId || undefined,
  });
  if (!inquiry.ok) return;

  if (inquiryLooksApproved(inquiry.status)) {
    if (
      inquiry.amount != null &&
      Math.abs(Number(inquiry.amount) - Number(payment.amount)) > 0.001
    ) {
      return;
    }
    if (
      inquiry.currency &&
      payment.currency &&
      inquiry.currency.toUpperCase() !== payment.currency.toUpperCase()
    ) {
      return;
    }
    await applyVerifiedProviderResult({
      reference,
      status: 'SUCCESS',
      transactionId: inquiry.transactionId || payment.transactionId || `INQ-${reference}`,
      amount: inquiry.amount,
      currency: inquiry.currency,
      providerState: inquiry.status,
    });
    return;
  }

  if (inquiryLooksFailed(inquiry.status)) {
    await applyVerifiedProviderResult({
      reference,
      status: 'FAILED',
      transactionId: inquiry.transactionId || payment.transactionId || `INQ-${reference}`,
      providerState: inquiry.status,
    });
  }
  // Unknown / pending inquiry statuses: leave PENDING (do not auto-fail).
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

    // Do not create a second charge while a PENDING Waafi request may still settle.
    if (existing?.status === 'PENDING') {
      if (existing.providerPurchaseSentAt) {
        return {
          reference: existing.reference,
          amount: Number(existing.amount),
          method: existing.method,
          phone: existing.phone,
          appointmentId: data.appointmentId,
          reservationExpiresAt: appt.reservationExpiresAt,
          status: existing.status,
          alreadyPending: true,
          message:
            'Payment already pending. Approve the Hormuud USSD prompt on your phone with your EVC Plus PIN.',
        };
      }
      // PENDING without a sent purchase (crash before Waafi call) — fall through to retry.
    }

    const waafiReady = isWaafiDirectApiConfigured();
    const canSimulate = allowDevPaymentSimulation();
    if (!waafiReady && !canSimulate) {
      throw new Error(
        'Payment provider is not configured. Set WAAFI_MERCHANT_UID, WAAFI_API_USER_ID, and WAAFI_API_KEY.',
      );
    }

    const fee = await resolveConsultationFee();
    const currency = env.WAAFI_CURRENCY || 'USD';
    const phone = normalizePhone(data.phone);
    // New reference on retry after FAILED so Waafi referenceId stays unique.
    const reference =
      existing?.status === 'PENDING' && !existing.providerPurchaseSentAt
        ? existing.reference
        : existing && existing.status !== 'PENDING'
          ? randomUUID().replace(/-/g, '').slice(0, 25)
          : undefined;

    const payment = await prisma.payment.upsert({
      where: { appointmentId: data.appointmentId },
      create: {
        appointmentId: data.appointmentId,
        patientId,
        amount: fee,
        currency,
        method: data.method,
        phone,
        status: 'PENDING',
        ...(reference ? { reference } : {}),
      },
      update: {
        method: data.method,
        phone,
        amount: fee,
        currency,
        status: 'PENDING',
        transactionId: null,
        issuerTransactionId: null,
        providerRequestId: null,
        providerState: null,
        providerPurchaseSentAt: null,
        paidAt: null,
        ...(reference ? { reference } : {}),
      },
    });

    if (canSimulate && !waafiReady) {
      scheduleDevProviderApproval(payment.reference);
      return {
        reference: payment.reference,
        amount: fee,
        method: data.method,
        phone,
        appointmentId: data.appointmentId,
        reservationExpiresAt: appt.reservationExpiresAt,
        status: payment.status,
        alreadyPending: false,
        message:
          'Approve the Hormuud USSD prompt on your phone and enter your EVC Plus PIN. Do not leave until payment completes.',
      };
    }

    const purchase = await waafiPurchase({
      referenceId: payment.reference,
      accountNo: phone,
      amount: fee,
      currency,
      description: `Dr Xaadle consultation ${payment.reference}`,
    });

    if (
      purchase.outcome === 'NOT_CONFIGURED' ||
      purchase.outcome === 'INVALID_INPUT'
    ) {
      await prisma.payment.update({
        where: { reference: payment.reference },
        data: {
          status: 'FAILED',
          providerState: purchase.outcome,
        },
      });
      throw new Error(
        purchase.outcome === 'NOT_CONFIGURED'
          ? 'Payment provider is not configured.'
          : purchase.message,
      );
    }

    if (purchase.outcome === 'TIMEOUT' || purchase.outcome === 'NETWORK_ERROR') {
      // Uncertain: request may have reached Waafi. Do not mark FAILED; do not re-charge.
      await prisma.payment.update({
        where: { reference: payment.reference },
        data: {
          providerPurchaseSentAt: new Date(),
          providerState: purchase.outcome,
          providerRequestId: purchase.requestId,
        },
      });
      return {
        reference: payment.reference,
        amount: fee,
        method: data.method,
        phone,
        appointmentId: data.appointmentId,
        reservationExpiresAt: appt.reservationExpiresAt,
        status: 'PENDING',
        alreadyPending: false,
        message:
          'Payment request was sent. Approve the Hormuud USSD prompt if it appears, then wait while we confirm with the provider.',
      };
    }

    if (
      purchase.outcome === 'APPROVED' ||
      purchase.outcome === 'DECLINED' ||
      purchase.outcome === 'FAILED' ||
      purchase.outcome === 'PENDING'
    ) {
      await prisma.payment.update({
        where: { reference: payment.reference },
        data: {
          providerPurchaseSentAt: new Date(),
          providerRequestId: purchase.requestId,
          providerState: purchase.state || purchase.outcome,
          transactionId: purchase.transactionId,
          issuerTransactionId: purchase.issuerTransactionId,
        },
      });
    }

    if (purchase.outcome === 'APPROVED') {
      // Trusted sync confirmation from Waafi (params.state === APPROVED).
      const applied = await applyVerifiedProviderResult({
        reference: payment.reference,
        status: 'SUCCESS',
        transactionId: purchase.transactionId || `WAAFI-${payment.reference}`,
        amount: purchase.txAmount ?? fee,
        currency,
        issuerTransactionId: purchase.issuerTransactionId,
        providerState: purchase.state || 'APPROVED',
      });
      if (!applied.accepted && !applied.duplicate) {
        // Keep PENDING for webhook/inquiry rather than lying about FAILED after possible charge.
        return {
          reference: payment.reference,
          amount: fee,
          method: data.method,
          phone,
          appointmentId: data.appointmentId,
          reservationExpiresAt: appt.reservationExpiresAt,
          status: 'PENDING',
          alreadyPending: false,
          message:
            'Payment reported by provider; confirming. Keep this screen open.',
        };
      }
      return {
        reference: payment.reference,
        amount: fee,
        method: data.method,
        phone,
        appointmentId: data.appointmentId,
        reservationExpiresAt: appt.reservationExpiresAt,
        status: 'SUCCESS',
        alreadyPending: false,
        message: 'Payment confirmed.',
      };
    }

    if (purchase.outcome === 'DECLINED' || purchase.outcome === 'FAILED') {
      await applyVerifiedProviderResult({
        reference: payment.reference,
        status: 'FAILED',
        transactionId: purchase.transactionId || `WAAFI-${payment.reference}`,
        issuerTransactionId: purchase.issuerTransactionId,
        providerState: purchase.state || purchase.outcome,
      });
      throw new Error(
        purchase.responseMsg ||
          'Payment was declined. Please try again with a valid EVC Plus number.',
      );
    }

    // PENDING / waiting for USSD completion + webhook
    return {
      reference: payment.reference,
      amount: fee,
      method: data.method,
      phone,
      appointmentId: data.appointmentId,
      reservationExpiresAt: appt.reservationExpiresAt,
      status: 'PENDING',
      alreadyPending: false,
      message:
        'Approve the Hormuud USSD prompt on your phone and enter your EVC Plus PIN. Do not leave until payment completes.',
    };
  },

  /**
   * Authenticated poll endpoint for EVC USSD flow.
   * Read-only from the client; may reconcile via official HPP_GETTRANINFO.
   */
  getPaymentStatus: async (reference: string, patientId: string) => {
    const payment = await prisma.payment.findUnique({
      where: { reference },
      select: {
        id: true,
        reference: true,
        appointmentId: true,
        patientId: true,
        status: true,
        amount: true,
        method: true,
        phone: true,
        transactionId: true,
        paidAt: true,
        updatedAt: true,
        appointment: { select: { status: true } },
      },
    });

    if (!payment) throw new Error('Payment not found.');
    if (payment.patientId !== patientId) throw new Error('Access denied.');

    if (payment.status === 'PENDING') {
      await reconcilePendingWithInquiry(reference);
      const refreshed = await prisma.payment.findUnique({
        where: { reference },
        select: {
          id: true,
          reference: true,
          appointmentId: true,
          patientId: true,
          status: true,
          amount: true,
          method: true,
          phone: true,
          transactionId: true,
          paidAt: true,
          updatedAt: true,
          appointment: { select: { status: true } },
        },
      });
      if (refreshed) {
        return {
          ...toSafePaymentStatus(refreshed),
          appointmentStatus: refreshed.appointment.status,
        };
      }
    }

    return {
      ...toSafePaymentStatus(payment),
      appointmentStatus: payment.appointment.status,
    };
  },

  /**
   * @deprecated Legacy OTP confirm for older app builds.
   * New EVC Plus flow must poll getPaymentStatus / wait for webhook instead.
   */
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

    if (!allowDevPaymentSimulation()) {
      throw new Error(
        'In-app OTP confirmation is retired. Approve the Hormuud USSD prompt on your phone, or wait for provider confirmation.',
      );
    }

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

    const result = await applyVerifiedProviderResult({
      reference: data.reference,
      status: 'SUCCESS',
      transactionId: `TXN-DEV-LEGACY-${Date.now()}`,
      amount: Number(payment.amount),
    });
    if (!result.accepted) {
      throw new Error('Could not confirm payment.');
    }

    return prisma.payment.findUniqueOrThrow({
      where: { reference: data.reference },
    });
  },

  /**
   * Waafi webhook handler. Requires HMAC verification except for unsigned webhook.test.
   */
  handleWaafiWebhook: async (input: {
    headers: {
      timestamp?: string;
      eventId?: string;
      signature?: string;
      signatureAlg?: string;
    };
    rawBody: Buffer;
    body: Record<string, unknown>;
  }): Promise<{
    received: boolean;
    accepted: boolean;
    reason?: string;
    duplicate?: boolean;
    test?: boolean;
    ignored?: boolean;
  }> => {
    const event = String(input.body.event || '');

    if (event === 'webhook.test') {
      return { received: true, accepted: true, test: true };
    }

    if (!isWaafiWebhookConfigured()) {
      console.warn('Waafi webhook rejected: WAAFI_WEBHOOK_SECRET not configured.');
      return { received: true, accepted: false, reason: 'webhook_not_configured' };
    }

    const verified = verifyWaafiWebhookSignature({
      timestamp: String(input.headers.timestamp || ''),
      eventId: String(input.headers.eventId || ''),
      signature: String(input.headers.signature || ''),
      rawBody: input.rawBody,
      secret: env.WAAFI_WEBHOOK_SECRET,
    });
    if (!verified.ok) {
      return { received: true, accepted: false, reason: verified.reason };
    }

    if (
      input.headers.signatureAlg &&
      String(input.headers.signatureAlg).toUpperCase() !== 'HMAC-SHA256'
    ) {
      return { received: true, accepted: false, reason: 'unsupported_signature_alg' };
    }

    const eventId = String(input.headers.eventId);
    const already = await prisma.processedWebhookEvent.findUnique({
      where: { eventId },
    });
    if (already) {
      return { received: true, accepted: true, duplicate: true };
    }

    const merchantUid = String(input.body.merchant_uid || '');
    if (
      merchantUid &&
      env.WAAFI_MERCHANT_UID &&
      merchantUid !== env.WAAFI_MERCHANT_UID
    ) {
      return { received: true, accepted: false, reason: 'merchant_mismatch' };
    }

    const payment = (input.body.payment || {}) as Record<string, unknown>;
    const reference = String(payment.reference_id || '');
    const transactionId = String(payment.transaction_id || '');
    const amount =
      payment.amount != null && payment.amount !== ''
        ? Number(payment.amount)
        : undefined;
    const currency =
      payment.currency != null ? String(payment.currency) : undefined;
    const providerStatus = String(payment.status || '').toUpperCase();

    // Acknowledge unknown future events without failing delivery.
    if (
      event !== 'authorization' &&
      event !== 'declined' &&
      event !== 'refund' &&
      event !== 'void'
    ) {
      await prisma.processedWebhookEvent.create({
        data: { eventId, eventType: event, reference: reference || null },
      });
      return { received: true, accepted: true, ignored: true };
    }

    if (event === 'refund' || event === 'void') {
      const originalTxn = String(
        payment.original_transaction_id || transactionId || '',
      );
      if (!originalTxn || originalTxn === '0') {
        await prisma.processedWebhookEvent.create({
          data: { eventId, eventType: event, reference: reference || null },
        });
        return { received: true, accepted: false, reason: 'missing_transaction' };
      }

      const existingPay = await prisma.payment.findFirst({
        where: {
          OR: [
            ...(reference ? [{ reference }] : []),
            { transactionId: originalTxn },
          ],
        },
      });

      if (
        existingPay &&
        providerStatus === 'APPROVED' &&
        existingPay.status === 'SUCCESS'
      ) {
        await prisma.payment.update({
          where: { id: existingPay.id },
          data: {
            status: 'REFUNDED',
            providerState: event === 'void' ? 'CANCELLED' : 'REFUNDED',
          },
        });
      }

      await prisma.processedWebhookEvent.create({
        data: {
          eventId,
          eventType: event,
          reference: existingPay?.reference || reference || null,
        },
      });
      return { received: true, accepted: true };
    }

    if (!reference) {
      return { received: true, accepted: false, reason: 'missing_reference' };
    }

    let mapped: 'SUCCESS' | 'FAILED' | null = null;
    if (event === 'authorization' && providerStatus === 'APPROVED') {
      mapped = 'SUCCESS';
    } else if (
      event === 'authorization' ||
      event === 'declined'
    ) {
      mapped = 'FAILED';
    }

    if (!mapped) {
      await prisma.processedWebhookEvent.create({
        data: { eventId, eventType: event, reference },
      });
      return { received: true, accepted: true, ignored: true };
    }

    const result = await applyVerifiedProviderResult({
      reference,
      status: mapped,
      transactionId: transactionId && transactionId !== '0' ? transactionId : `WH-${eventId}`,
      amount,
      currency,
      issuerTransactionId:
        payment.transfer_code != null ? String(payment.transfer_code) : undefined,
      providerState: providerStatus || event,
    });

    if (result.accepted) {
      await prisma.processedWebhookEvent.create({
        data: { eventId, eventType: event, reference },
      });
    }

    return {
      received: true,
      accepted: result.accepted,
      ...(result.duplicate ? { duplicate: true } : {}),
      ...(result.reason ? { reason: result.reason } : {}),
    };
  },

  /** @deprecated Prefer handleWaafiWebhook with HMAC headers. */
  handleWebhook: async (data: WebhookInput) => {
    // Unsigned legacy body is never trusted when webhook secret is configured,
    // and never accepted for SUCCESS/FAILED in production without Waafi HMAC.
    if (isWaafiWebhookConfigured() || env.NODE_ENV === 'production') {
      return {
        received: true,
        accepted: false,
        reason: 'unsigned_webhook_rejected',
      };
    }
    if (!allowDevPaymentSimulation()) {
      return {
        received: true,
        accepted: false,
        reason: 'unsigned_webhook_rejected',
      };
    }

    const payment = await prisma.payment.findUnique({
      where: { reference: data.reference },
    });
    if (!payment) {
      return { received: true, accepted: false };
    }

    const result = await applyVerifiedProviderResult({
      reference: data.reference,
      status: data.status,
      transactionId: data.transactionId,
      amount: data.amount,
    });

    return {
      received: true,
      accepted: result.accepted,
      ...(result.duplicate ? { duplicate: true } : {}),
    };
  },

  getMyPayments: async (patientId: string) => {
    return prisma.payment.findMany({
      where: { patientId },
      include: {
        appointment: {
          select: { scheduledAt: true, symptoms: true, status: true },
        },
      },
      orderBy: { createdAt: 'desc' },
    });
  },

  getReceipt: async (appointmentId: string, requesterId: string) => {
    const payment = await prisma.payment.findUnique({
      where: { appointmentId },
      include: {
        appointment: {
          select: { scheduledAt: true, status: true, queueNumber: true },
        },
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

    if (isWaafiDirectApiConfigured()) {
      if (!payment.transactionId) {
        throw new Error(
          'Cannot reverse payment: missing provider transactionId.',
        );
      }
      const reversal = await waafiReversal({
        transactionId: payment.transactionId,
        description: `Refund ${payment.reference}`,
      });
      if (!reversal.ok) {
        throw new Error(reversal.message || 'Waafi reversal failed.');
      }
    } else if (env.NODE_ENV === 'production') {
      throw new Error('Payment provider is not configured for refunds.');
    }

    const updated = await prisma.payment.update({
      where: { appointmentId },
      data: { status: 'REFUNDED', providerState: 'REFUNDED' },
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
        getIO()
          .to(userRoom(payment.patient.id))
          .emit('payment:refunded', { appointmentId });
      } catch (_) {}
    }

    return updated;
  },
};
