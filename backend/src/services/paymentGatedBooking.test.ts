import { beforeEach, describe, expect, it, vi } from 'vitest';

const envState = vi.hoisted(() => ({
  NODE_ENV: 'development' as string,
  WAAFI_ALLOW_DEV_SIMULATION: true,
  WAAFI_MERCHANT_UID: '',
  WAAFI_API_USER_ID: '',
  WAAFI_API_KEY: '',
  WAAFI_WEBHOOK_SECRET: '',
  WAAFI_CURRENCY: 'USD',
  WAAFI_STORE_ID: '',
  WAAFI_HPP_KEY: '',
}));

const waafiMocks = vi.hoisted(() => ({
  waafiPurchase: vi.fn(),
  waafiGetTranInfo: vi.fn(),
  waafiReversal: vi.fn(),
  verifyWaafiWebhookSignature: vi.fn(),
  inquiryLooksApproved: (s: string) => String(s).toUpperCase() === 'APPROVED',
  inquiryLooksFailed: (s: string) =>
    ['DECLINED', 'FAILED', 'CANCELLED', 'CANCELED'].includes(
      String(s).toUpperCase(),
    ),
}));

vi.mock('../config/env', () => ({
  env: {
    get NODE_ENV() {
      return envState.NODE_ENV;
    },
    get WAAFI_ALLOW_DEV_SIMULATION() {
      return envState.WAAFI_ALLOW_DEV_SIMULATION;
    },
    get WAAFI_MERCHANT_UID() {
      return envState.WAAFI_MERCHANT_UID;
    },
    get WAAFI_API_USER_ID() {
      return envState.WAAFI_API_USER_ID;
    },
    get WAAFI_API_KEY() {
      return envState.WAAFI_API_KEY;
    },
    get WAAFI_WEBHOOK_SECRET() {
      return envState.WAAFI_WEBHOOK_SECRET;
    },
    get WAAFI_CURRENCY() {
      return envState.WAAFI_CURRENCY;
    },
    get WAAFI_STORE_ID() {
      return envState.WAAFI_STORE_ID;
    },
    get WAAFI_HPP_KEY() {
      return envState.WAAFI_HPP_KEY;
    },
  },
  allowDevPaymentSimulation: () =>
    envState.NODE_ENV !== 'production' &&
    envState.WAAFI_ALLOW_DEV_SIMULATION &&
    !(
      envState.WAAFI_MERCHANT_UID &&
      envState.WAAFI_API_USER_ID &&
      envState.WAAFI_API_KEY
    ),
  isWaafiDirectApiConfigured: () =>
    Boolean(
      envState.WAAFI_MERCHANT_UID &&
        envState.WAAFI_API_USER_ID &&
        envState.WAAFI_API_KEY,
    ),
  isWaafiHppInquiryConfigured: () =>
    Boolean(
      envState.WAAFI_MERCHANT_UID &&
        envState.WAAFI_STORE_ID &&
        envState.WAAFI_HPP_KEY,
    ),
  isWaafiWebhookConfigured: () =>
    Boolean(envState.WAAFI_WEBHOOK_SECRET && envState.WAAFI_MERCHANT_UID),
}));

vi.mock('../lib/waafi', () => waafiMocks);

vi.mock('../config/prisma', () => ({
  default: {
    appointment: {
      findUnique: vi.fn(),
      findFirst: vi.fn(),
      findMany: vi.fn(),
      create: vi.fn(),
      update: vi.fn(),
      updateMany: vi.fn(),
    },
    payment: {
      findUnique: vi.fn(),
      findFirst: vi.fn(),
      findUniqueOrThrow: vi.fn(),
      upsert: vi.fn(),
      update: vi.fn(),
      updateMany: vi.fn(),
    },
    processedWebhookEvent: {
      findUnique: vi.fn(),
      create: vi.fn(),
    },
    doctorProfile: {
      findFirst: vi.fn(),
    },
    user: {
      findFirst: vi.fn(),
    },
    $transaction: vi.fn(async (ops: unknown) => ops),
  },
}));

vi.mock('../lib/fcm', () => ({
  FcmTitles: {
    PAYMENT_CONFIRMED: 'Payment confirmed',
    NEW_APPOINTMENT: 'New appointment',
    APPOINTMENT_APPROVED: 'Approved',
  },
  sendPushNotification: vi.fn(),
}));

vi.mock('../lib/email', () => ({
  sendNewAppointmentEmail: vi.fn(),
  sendAppointmentConfirmationEmail: vi.fn(),
  sendAppointmentReminderEmail: vi.fn(),
}));

vi.mock('./notificationService', () => ({
  createNotification: vi.fn(async (data: { title: string; body: string }) => ({
    id: 'notif-1',
    title: data.title,
    body: data.body,
    createdAt: new Date(),
  })),
}));

vi.mock('../config/socket', () => ({
  getIO: vi.fn(() => ({
    to: vi.fn(() => ({ emit: vi.fn() })),
  })),
}));

vi.mock('../lib/waitlistNotify', () => ({
  notifyWaitlistForFreedSlot: vi.fn(() => Promise.resolve()),
}));

vi.mock('../lib/realtimeNotification', () => ({
  emitRealtimeNotification: vi.fn(),
}));

import prisma from '../config/prisma';
import {
  appointmentService,
  holdsSlotWhere,
  RESERVATION_TTL_MS,
} from './appointmentService';
import { paymentService } from './paymentService';

const futureSlot = new Date(Date.now() + 24 * 60 * 60 * 1000);

describe('holdsSlotWhere', () => {
  it('includes active PENDING_PAYMENT holds and paid PENDING/APPROVED', () => {
    const now = new Date('2026-11-02T10:00:00.000Z');
    expect(holdsSlotWhere(now)).toEqual({
      OR: [
        { status: 'APPROVED' },
        {
          status: 'PENDING',
          payment: { status: 'SUCCESS' },
        },
        {
          status: 'PENDING_PAYMENT',
          reservationExpiresAt: { gt: now },
        },
      ],
    });
  });
});

describe('appointmentService.createAppointment', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    envState.NODE_ENV = 'development';
    vi.mocked(prisma.appointment.updateMany).mockResolvedValue({ count: 0 });
    vi.mocked(prisma.appointment.findFirst).mockResolvedValue(null);
    vi.mocked(prisma.doctorProfile.findFirst).mockResolvedValue({
      consultationFee: 12,
    } as never);
  });

  it('creates PENDING_PAYMENT reservation with 10m expiry and fee', async () => {
    const expiresAt = new Date(Date.now() + RESERVATION_TTL_MS);
    vi.mocked(prisma.appointment.create).mockResolvedValue({
      id: 'appt-1',
      patientId: 'patient-1',
      status: 'PENDING_PAYMENT',
      scheduledAt: futureSlot,
      reservationExpiresAt: expiresAt,
      payment: null,
      patient: { id: 'patient-1', fullName: 'Amina', phone: '25261', avatarUrl: null },
    } as never);

    const result = await appointmentService.createAppointment('patient-1', {
      scheduledAt: futureSlot.toISOString(),
      symptoms: 'Headache and fever',
      severity: 4,
      duration: '2 days',
    });

    expect(result.status).toBe('PENDING_PAYMENT');
    expect(result.consultationFee).toBe(12);
  });

  it('rejects conflicting slot while another reservation holds it', async () => {
    vi.mocked(prisma.appointment.findFirst).mockResolvedValueOnce({
      id: 'other',
    } as never);

    await expect(
      appointmentService.createAppointment('patient-1', {
        scheduledAt: futureSlot.toISOString(),
        symptoms: 'Headache and fever',
        severity: 4,
        duration: '2 days',
      }),
    ).rejects.toThrow('This time slot is already booked.');
  });
});

describe('appointmentService.approveAppointment', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('rejects approve without successful payment', async () => {
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue({
      id: 'appt-1',
      status: 'PENDING',
      payment: { status: 'PENDING' },
      patient: { fullName: 'Amina', fcmToken: null, email: null },
      scheduledAt: futureSlot,
      patientId: 'patient-1',
    } as never);

    await expect(appointmentService.approveAppointment('appt-1')).rejects.toThrow(
      'Payment must be completed before approval.',
    );
  });
});

describe('paymentService EVC USSD flow', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    envState.NODE_ENV = 'development';
    envState.WAAFI_ALLOW_DEV_SIMULATION = true;
    envState.WAAFI_MERCHANT_UID = '';
    envState.WAAFI_API_USER_ID = '';
    envState.WAAFI_API_KEY = '';
    envState.WAAFI_WEBHOOK_SECRET = '';
    envState.WAAFI_STORE_ID = '';
    envState.WAAFI_HPP_KEY = '';
    vi.mocked(prisma.doctorProfile.findFirst).mockResolvedValue({
      consultationFee: 5,
    } as never);
    vi.mocked(prisma.processedWebhookEvent.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.processedWebhookEvent.create).mockResolvedValue({
      id: 'evt-row',
    } as never);
  });

  it('initiates PENDING payment without OTP fields (dev simulation)', async () => {
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue({
      id: 'appt-1',
      patientId: 'patient-1',
      status: 'PENDING_PAYMENT',
      reservationExpiresAt: new Date(Date.now() + 60_000),
    } as never);
    vi.mocked(prisma.payment.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.payment.upsert).mockResolvedValue({
      reference: 'PAY-1',
      amount: 5,
      status: 'PENDING',
    } as never);

    const result = await paymentService.initiatePayment('patient-1', {
      appointmentId: 'appt-1',
      method: 'EVC_PLUS' as never,
      phone: '252618555014',
    });

    expect(result.amount).toBe(5);
    expect(result.reference).toBe('PAY-1');
    expect(result.status).toBe('PENDING');
    expect(result).not.toHaveProperty('otp');
    expect(String(result.message).toLowerCase()).toContain('ussd');
    expect(waafiMocks.waafiPurchase).not.toHaveBeenCalled();
  });

  it('calls waafiPurchase when direct API is configured', async () => {
    envState.WAAFI_ALLOW_DEV_SIMULATION = false;
    envState.WAAFI_MERCHANT_UID = 'M1';
    envState.WAAFI_API_USER_ID = 'U1';
    envState.WAAFI_API_KEY = 'K1';
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue({
      id: 'appt-1',
      patientId: 'patient-1',
      status: 'PENDING_PAYMENT',
      reservationExpiresAt: new Date(Date.now() + 60_000),
    } as never);
    vi.mocked(prisma.payment.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.payment.upsert).mockResolvedValue({
      reference: 'PAY-1',
      amount: 5,
      status: 'PENDING',
    } as never);
    vi.mocked(prisma.payment.update).mockResolvedValue({
      reference: 'PAY-1',
      status: 'PENDING',
    } as never);
    waafiMocks.waafiPurchase.mockResolvedValue({
      outcome: 'PENDING',
      requestId: 'req-1',
      responseCode: '2001',
      responseMsg: 'RCS_SUCCESS',
      state: 'PENDING',
      rawSafe: {},
    });

    const result = await paymentService.initiatePayment('patient-1', {
      appointmentId: 'appt-1',
      method: 'EVC_PLUS' as never,
      phone: '0618555014',
    });

    expect(waafiMocks.waafiPurchase).toHaveBeenCalledOnce();
    expect(result.status).toBe('PENDING');
    expect(result.reference).toBe('PAY-1');
  });

  it('rejects initiation when provider config is missing and simulation is off', async () => {
    envState.WAAFI_ALLOW_DEV_SIMULATION = false;
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue({
      id: 'appt-1',
      patientId: 'patient-1',
      status: 'PENDING_PAYMENT',
      reservationExpiresAt: new Date(Date.now() + 60_000),
    } as never);
    vi.mocked(prisma.payment.findUnique).mockResolvedValue(null);

    await expect(
      paymentService.initiatePayment('patient-1', {
        appointmentId: 'appt-1',
        method: 'EVC_PLUS' as never,
        phone: '252618555014',
      }),
    ).rejects.toThrow(/not configured/i);
  });

  it('keeps PENDING on purchase timeout (no auto-fail, no second charge flag)', async () => {
    envState.WAAFI_ALLOW_DEV_SIMULATION = false;
    envState.WAAFI_MERCHANT_UID = 'M1';
    envState.WAAFI_API_USER_ID = 'U1';
    envState.WAAFI_API_KEY = 'K1';
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue({
      id: 'appt-1',
      patientId: 'patient-1',
      status: 'PENDING_PAYMENT',
      reservationExpiresAt: new Date(Date.now() + 60_000),
    } as never);
    vi.mocked(prisma.payment.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.payment.upsert).mockResolvedValue({
      reference: 'PAY-1',
      amount: 5,
      status: 'PENDING',
    } as never);
    vi.mocked(prisma.payment.update).mockResolvedValue({
      reference: 'PAY-1',
      status: 'PENDING',
    } as never);
    waafiMocks.waafiPurchase.mockResolvedValue({
      outcome: 'TIMEOUT',
      message: 'timed out',
    });

    const result = await paymentService.initiatePayment('patient-1', {
      appointmentId: 'appt-1',
      method: 'EVC_PLUS' as never,
      phone: '252618555014',
    });

    expect(result.status).toBe('PENDING');
    expect(prisma.payment.update).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          providerPurchaseSentAt: expect.any(Date),
          providerState: 'TIMEOUT',
        }),
      }),
    );
  });

  it('returns existing PENDING payment instead of duplicate charge', async () => {
    vi.mocked(prisma.appointment.findUnique).mockResolvedValue({
      id: 'appt-1',
      patientId: 'patient-1',
      status: 'PENDING_PAYMENT',
      reservationExpiresAt: new Date(Date.now() + 60_000),
    } as never);
    vi.mocked(prisma.payment.findUnique).mockResolvedValue({
      reference: 'PAY-EXISTING',
      amount: 5,
      status: 'PENDING',
      method: 'EVC_PLUS',
      phone: '252618555014',
      providerPurchaseSentAt: new Date(),
    } as never);

    const result = await paymentService.initiatePayment('patient-1', {
      appointmentId: 'appt-1',
      method: 'EVC_PLUS' as never,
      phone: '252618555014',
    });

    expect(result.alreadyPending).toBe(true);
    expect(result.reference).toBe('PAY-EXISTING');
    expect(prisma.payment.upsert).not.toHaveBeenCalled();
    expect(waafiMocks.waafiPurchase).not.toHaveBeenCalled();
  });

  it('status is owner-only and read-only', async () => {
    vi.mocked(prisma.payment.findUnique).mockResolvedValue({
      id: 'pay-1',
      reference: 'PAY-1',
      appointmentId: 'appt-1',
      patientId: 'patient-1',
      status: 'PENDING',
      amount: 5,
      method: 'EVC_PLUS',
      phone: '25261',
      transactionId: null,
      paidAt: null,
      updatedAt: new Date(),
      appointment: { status: 'PENDING_PAYMENT' },
    } as never);

    const mine = await paymentService.getPaymentStatus('PAY-1', 'patient-1');
    expect(mine.status).toBe('PENDING');
    expect(mine.reference).toBe('PAY-1');

    await expect(
      paymentService.getPaymentStatus('PAY-1', 'patient-2'),
    ).rejects.toThrow('Access denied.');
  });

  it('verified Waafi authorization webhook marks SUCCESS', async () => {
    envState.WAAFI_MERCHANT_UID = 'M-TEST';
    envState.WAAFI_WEBHOOK_SECRET = 'whsec';
    waafiMocks.verifyWaafiWebhookSignature.mockReturnValue({ ok: true });

    vi.mocked(prisma.payment.findUnique).mockResolvedValue({
      reference: 'PAY-1',
      status: 'PENDING',
      amount: 5,
      currency: 'USD',
      appointmentId: 'appt-1',
      appointment: { status: 'PENDING_PAYMENT' },
    } as never);
    vi.mocked(prisma.payment.update).mockResolvedValue({
      reference: 'PAY-1',
      status: 'SUCCESS',
    } as never);
    vi.mocked(prisma.appointment.update).mockResolvedValue({
      id: 'appt-1',
      status: 'PENDING',
      scheduledAt: futureSlot,
      patient: { id: 'patient-1', fullName: 'Amina', fcmToken: null },
    } as never);
    vi.mocked(prisma.user.findFirst).mockResolvedValue(null);

    const body = {
      event: 'authorization',
      merchant_uid: 'M-TEST',
      payment: {
        reference_id: 'PAY-1',
        transaction_id: 'TXN-1',
        amount: 5,
        currency: 'USD',
        status: 'APPROVED',
      },
    };
    const rawBody = Buffer.from(JSON.stringify(body), 'utf8');

    const result = await paymentService.handleWaafiWebhook({
      headers: {
        timestamp: String(Math.floor(Date.now() / 1000)),
        eventId: '1151',
        signature: 'abc',
        signatureAlg: 'HMAC-SHA256',
      },
      rawBody,
      body,
    });

    expect(result.accepted).toBe(true);
    expect(prisma.appointment.update).toHaveBeenCalled();
    expect(prisma.processedWebhookEvent.create).toHaveBeenCalled();
  });

  it('rejects unauthenticated webhook for SUCCESS and FAILED', async () => {
    envState.WAAFI_MERCHANT_UID = 'M-TEST';
    envState.WAAFI_WEBHOOK_SECRET = 'whsec';
    waafiMocks.verifyWaafiWebhookSignature.mockReturnValue({
      ok: false,
      reason: 'Invalid webhook signature.',
    });

    const body = {
      event: 'authorization',
      merchant_uid: 'M-TEST',
      payment: {
        reference_id: 'PAY-1',
        transaction_id: 'TXN-1',
        amount: 5,
        currency: 'USD',
        status: 'APPROVED',
      },
    };

    const result = await paymentService.handleWaafiWebhook({
      headers: {
        timestamp: String(Math.floor(Date.now() / 1000)),
        eventId: '1151',
        signature: 'bad',
      },
      rawBody: Buffer.from(JSON.stringify(body)),
      body,
    });

    expect(result.accepted).toBe(false);
    expect(prisma.payment.update).not.toHaveBeenCalled();
  });

  it('duplicate webhook event id is idempotent', async () => {
    envState.WAAFI_MERCHANT_UID = 'M-TEST';
    envState.WAAFI_WEBHOOK_SECRET = 'whsec';
    waafiMocks.verifyWaafiWebhookSignature.mockReturnValue({ ok: true });
    vi.mocked(prisma.processedWebhookEvent.findUnique).mockResolvedValue({
      eventId: '1151',
    } as never);

    const result = await paymentService.handleWaafiWebhook({
      headers: {
        timestamp: String(Math.floor(Date.now() / 1000)),
        eventId: '1151',
        signature: 'ok',
      },
      rawBody: Buffer.from('{}'),
      body: { event: 'authorization', payment: {} },
    });

    expect(result).toEqual({
      received: true,
      accepted: true,
      duplicate: true,
    });
  });

  it('rejects webhook amount mismatch', async () => {
    envState.WAAFI_MERCHANT_UID = 'M-TEST';
    envState.WAAFI_WEBHOOK_SECRET = 'whsec';
    waafiMocks.verifyWaafiWebhookSignature.mockReturnValue({ ok: true });
    vi.mocked(prisma.payment.findUnique).mockResolvedValue({
      reference: 'PAY-1',
      status: 'PENDING',
      amount: 5,
      currency: 'USD',
      appointmentId: 'appt-1',
      appointment: { status: 'PENDING_PAYMENT' },
    } as never);

    const body = {
      event: 'authorization',
      merchant_uid: 'M-TEST',
      payment: {
        reference_id: 'PAY-1',
        transaction_id: 'TXN-1',
        amount: 99,
        currency: 'USD',
        status: 'APPROVED',
      },
    };

    const result = await paymentService.handleWaafiWebhook({
      headers: {
        timestamp: String(Math.floor(Date.now() / 1000)),
        eventId: '1152',
        signature: 'ok',
      },
      rawBody: Buffer.from(JSON.stringify(body)),
      body,
    });

    expect(result.accepted).toBe(false);
    expect(result.reason).toBe('amount_mismatch');
  });

  it('rejects unsigned legacy webhook when secret configured', async () => {
    envState.WAAFI_MERCHANT_UID = 'M-TEST';
    envState.WAAFI_WEBHOOK_SECRET = 'whsec';

    const result = await paymentService.handleWebhook({
      reference: 'PAY-1',
      transactionId: 'TXN-1',
      status: 'SUCCESS',
      amount: 5,
    });

    expect(result).toEqual({
      received: true,
      accepted: false,
      reason: 'unsigned_webhook_rejected',
    });
  });

  it('production legacy confirm rejects OTP success path', async () => {
    envState.NODE_ENV = 'production';
    envState.WAAFI_ALLOW_DEV_SIMULATION = false;
    envState.WAAFI_MERCHANT_UID = 'M1';
    envState.WAAFI_API_USER_ID = 'U1';
    envState.WAAFI_API_KEY = 'K1';
    vi.mocked(prisma.payment.findUnique).mockResolvedValue({
      reference: 'PAY-1',
      status: 'PENDING',
      amount: 5,
      appointmentId: 'appt-1',
      patient: { id: 'patient-1', fcmToken: null },
      appointment: {
        status: 'PENDING_PAYMENT',
        reservationExpiresAt: new Date(Date.now() + 60_000),
      },
    } as never);

    await expect(
      paymentService.confirmPayment({ reference: 'PAY-1', otp: '000000' }),
    ).rejects.toThrow(/retired|Hormuud USSD/i);
  });

  it('reconciles PENDING via inquiry on status poll', async () => {
    envState.WAAFI_MERCHANT_UID = 'M1';
    envState.WAAFI_STORE_ID = 'S1';
    envState.WAAFI_HPP_KEY = 'H1';
    waafiMocks.waafiGetTranInfo.mockResolvedValue({
      ok: true,
      status: 'APPROVED',
      transactionId: 'TXN-99',
      amount: 5,
      currency: 'USD',
      rawSafe: {},
    });

    let paid = false;
    vi.mocked(prisma.payment.findUnique).mockImplementation(async () => {
      if (!paid) {
        return {
          id: 'pay-1',
          reference: 'PAY-1',
          appointmentId: 'appt-1',
          patientId: 'patient-1',
          status: 'PENDING',
          amount: 5,
          currency: 'USD',
          method: 'EVC_PLUS',
          phone: '25261',
          transactionId: null,
          paidAt: null,
          updatedAt: new Date(),
          appointment: { status: 'PENDING_PAYMENT' },
        } as never;
      }
      return {
        id: 'pay-1',
        reference: 'PAY-1',
        appointmentId: 'appt-1',
        patientId: 'patient-1',
        status: 'SUCCESS',
        amount: 5,
        currency: 'USD',
        method: 'EVC_PLUS',
        phone: '25261',
        transactionId: 'TXN-99',
        paidAt: new Date(),
        updatedAt: new Date(),
        appointment: { status: 'PENDING' },
      } as never;
    });

    vi.mocked(prisma.payment.update).mockImplementation(async () => {
      paid = true;
      return { status: 'SUCCESS' } as never;
    });
    vi.mocked(prisma.appointment.update).mockResolvedValue({
      id: 'appt-1',
      status: 'PENDING',
      scheduledAt: futureSlot,
      patient: { id: 'patient-1', fullName: 'Amina', fcmToken: null },
    } as never);
    vi.mocked(prisma.user.findFirst).mockResolvedValue(null);

    const mine = await paymentService.getPaymentStatus('PAY-1', 'patient-1');
    expect(waafiMocks.waafiGetTranInfo).toHaveBeenCalled();
    expect(mine.status).toBe('SUCCESS');
  });
});
