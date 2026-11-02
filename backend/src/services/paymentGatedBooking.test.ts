import { beforeEach, describe, expect, it, vi } from 'vitest';

const envState = vi.hoisted(() => ({ NODE_ENV: 'development' as string }));

vi.mock('../config/env', () => ({
  env: {
    get NODE_ENV() {
      return envState.NODE_ENV;
    },
  },
}));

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
      upsert: vi.fn(),
      update: vi.fn(),
      updateMany: vi.fn(),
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
  createNotification: vi.fn(),
}));

vi.mock('../config/socket', () => ({
  getIO: vi.fn(() => ({
    to: vi.fn(() => ({ emit: vi.fn() })),
  })),
}));

vi.mock('../lib/waitlistNotify', () => ({
  notifyWaitlistForFreedSlot: vi.fn(() => Promise.resolve()),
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

    expect(prisma.appointment.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          status: 'PENDING_PAYMENT',
          patientId: 'patient-1',
          reservationExpiresAt: expect.any(Date),
        }),
      }),
    );
    expect(result.status).toBe('PENDING_PAYMENT');
    expect(result.consultationFee).toBe(12);
    expect(result.reservationExpiresAt).toBeInstanceOf(Date);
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

describe('appointmentService.expireUnpaidReservations', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('marks unpaid reservations EXPIRED and pending payments EXPIRED', async () => {
    vi.mocked(prisma.appointment.findMany).mockResolvedValue([
      { id: 'appt-exp' },
    ] as never);
    vi.mocked(prisma.$transaction).mockResolvedValue([] as never);

    const count = await appointmentService.expireUnpaidReservations();
    expect(count).toBe(1);
    expect(prisma.$transaction).toHaveBeenCalled();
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

describe('paymentService', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    envState.NODE_ENV = 'development';
    vi.mocked(prisma.doctorProfile.findFirst).mockResolvedValue({
      consultationFee: 5,
    } as never);
  });

  it('initiates only for PENDING_PAYMENT appointments using server fee', async () => {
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
    } as never);

    const result = await paymentService.initiatePayment('patient-1', {
      appointmentId: 'appt-1',
      method: 'EVC_PLUS' as never,
      phone: '252618555014',
    });

    expect(result.amount).toBe(5);
    expect(result.reference).toBe('PAY-1');
    expect(result.mockAllowed).toBe(true);
  });

  it('mock confirm success moves appointment to PENDING paid', async () => {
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

    const updated = await paymentService.confirmPayment({
      reference: 'PAY-1',
      otp: '1234',
    });

    expect(updated.status).toBe('SUCCESS');
    expect(prisma.appointment.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'appt-1' },
        data: {
          status: 'PENDING',
          reservationExpiresAt: null,
        },
      }),
    );
  });

  it('rejects mock confirm in production', async () => {
    envState.NODE_ENV = 'production';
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
      paymentService.confirmPayment({ reference: 'PAY-1', otp: '1234' }),
    ).rejects.toThrow(
      'Payment confirmation is unavailable until a live payment provider is configured.',
    );
  });

  it('webhook SUCCESS is idempotent when already paid', async () => {
    vi.mocked(prisma.payment.findUnique).mockResolvedValue({
      reference: 'PAY-1',
      status: 'SUCCESS',
      amount: 5,
      appointment: { status: 'PENDING' },
    } as never);

    const result = await paymentService.handleWebhook({
      reference: 'PAY-1',
      transactionId: 'TXN-1',
      status: 'SUCCESS',
      amount: 5,
    });

    expect(result).toEqual({
      received: true,
      accepted: true,
      duplicate: true,
    });
    expect(prisma.payment.update).not.toHaveBeenCalled();
  });

  it('rejects webhook amount mismatch', async () => {
    vi.mocked(prisma.payment.findUnique).mockResolvedValue({
      reference: 'PAY-1',
      status: 'PENDING',
      amount: 5,
      appointmentId: 'appt-1',
      appointment: { status: 'PENDING_PAYMENT' },
    } as never);

    const result = await paymentService.handleWebhook({
      reference: 'PAY-1',
      transactionId: 'TXN-1',
      status: 'SUCCESS',
      amount: 99,
    });

    expect(result).toEqual({ received: true, accepted: false });
  });
});
