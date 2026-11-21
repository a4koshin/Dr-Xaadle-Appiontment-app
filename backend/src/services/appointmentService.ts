import { z } from 'zod';
import prisma from '../config/prisma';
import { sendPushNotification, FcmTitles } from '../lib/fcm';
import {
  sendAppointmentConfirmationEmail,
  sendAppointmentReminderEmail,
} from '../lib/email';
import { createNotification } from './notificationService';
import { getIO } from '../config/socket';
import { userRoom } from '../socket/roomUtils';
import { paymentService } from './paymentService';
import { notifyWaitlistForFreedSlot } from '../lib/waitlistNotify';
import { emitRealtimeNotification } from '../lib/realtimeNotification';

export const CreateAppointmentSchema = z.object({
  scheduledAt: z.string().datetime({ local: true }),
  symptoms: z.string().min(5).max(2000),
  severity: z.number().int().min(1).max(10),
  duration: z.string().min(1).max(100),
  notes: z.string().max(1000).optional(),
});

export const RescheduleAppointmentSchema = z.object({
  scheduledAt: z.string().datetime({ local: true }),
});

export const CancelAppointmentSchema = z
  .object({
    reason: z.string().trim().min(1).max(500).optional(),
  })
  .optional();

export type CreateAppointmentInput = z.infer<typeof CreateAppointmentSchema>;
export type RescheduleAppointmentInput = z.infer<typeof RescheduleAppointmentSchema>;
export type CancelAppointmentInput = z.infer<typeof CancelAppointmentSchema>;

const patientPublicSelect = {
  id: true,
  fullName: true,
  phone: true,
  avatarUrl: true,
  fcmToken: true,
  healthProfile: { select: { age: true } },
} as const;

/** Soft hold window for unpaid slot reservations. */
export const RESERVATION_TTL_MS = 10 * 60 * 1000;

/** Clinic day bounds in East Africa Time (UTC+3) for daily queue numbering. */
export function queueDayBounds(scheduledAt: Date): { start: Date; end: Date } {
  const offsetMs = 3 * 60 * 60 * 1000;
  const local = new Date(scheduledAt.getTime() + offsetMs);
  const y = local.getUTCFullYear();
  const m = local.getUTCMonth();
  const d = local.getUTCDate();
  const start = new Date(Date.UTC(y, m, d) - offsetMs);
  const end = new Date(Date.UTC(y, m, d + 1) - offsetMs);
  return { start, end };
}

async function nextQueueNumberForDay(
  scheduledAt: Date,
  // Interactive transaction client (same appointment API surface as prisma).
  tx: { appointment: typeof prisma.appointment },
): Promise<number> {
  const { start, end } = queueDayBounds(scheduledAt);
  const result = await tx.appointment.aggregate({
    where: {
      scheduledAt: { gte: start, lt: end },
      queueNumber: { not: null },
      status: { notIn: ['CANCELLED', 'EXPIRED'] },
    },
    _max: { queueNumber: true },
  });
  return (result._max.queueNumber ?? 0) + 1;
}

/** Appointments that hold a time slot (paid / approved / active unpaid reservation). */
export function holdsSlotWhere(now: Date = new Date()) {
  return {
    OR: [
      { status: 'APPROVED' as const },
      {
        status: 'PENDING' as const,
        payment: { status: 'SUCCESS' as const },
      },
      {
        status: 'PENDING_PAYMENT' as const,
        reservationExpiresAt: { gt: now },
      },
    ],
  };
}

/** Active paid booking that blocks another patient booking. */
const activePaidBookingWhere = {
  OR: [
    { status: 'APPROVED' as const },
    {
      status: 'PENDING' as const,
      payment: { status: 'SUCCESS' as const },
    },
  ],
};

async function cancelUnpaidReservations(patientId: string) {
  await prisma.appointment.updateMany({
    where: {
      patientId,
      OR: [
        { status: 'PENDING_PAYMENT' },
        {
          status: 'PENDING',
          OR: [
            { payment: { is: null } },
            { payment: { status: { not: 'SUCCESS' } } },
          ],
        },
      ],
    },
    data: { status: 'CANCELLED', reservationExpiresAt: null },
  });
}

async function getConsultationFee(): Promise<number> {
  const profile = await prisma.doctorProfile.findFirst({
    select: { consultationFee: true },
  });
  const fee = profile?.consultationFee;
  return typeof fee === 'number' && fee > 0 ? fee : 5;
}

function buildDeclineMessage(
  scheduledStr: string,
  payment?: { status: string; amount: unknown } | null,
): string {
  const base = `Your appointment on ${scheduledStr} was declined.`;
  if (payment?.status === 'SUCCESS') {
    const amount = Number(payment.amount).toFixed(2);
    return `${base} We will refund your payment of $${amount}. You will be notified once the refund is complete.`;
  }
  return `${base} Please book a new appointment when you are ready.`;
}

export const appointmentService = {
  createAppointment: async (patientId: string, data: CreateAppointmentInput) => {
    const scheduledAt = new Date(data.scheduledAt);
    if (Number.isNaN(scheduledAt.getTime()) || scheduledAt.getTime() <= Date.now()) {
      throw new Error('Please choose a future time slot.');
    }

    await cancelUnpaidReservations(patientId);

    const conflict = await prisma.appointment.findFirst({
      where: {
        scheduledAt,
        ...holdsSlotWhere(),
      },
    });
    if (conflict) throw new Error('This time slot is already booked.');

    const existingPaid = await prisma.appointment.findFirst({
      where: {
        patientId,
        ...activePaidBookingWhere,
      },
    });
    if (existingPaid) {
      throw new Error('You already have an active appointment.');
    }

    const reservationExpiresAt = new Date(Date.now() + RESERVATION_TTL_MS);
    const consultationFee = await getConsultationFee();

    const appointment = await prisma.$transaction(async (tx) => {
      const queueNumber = await nextQueueNumberForDay(scheduledAt, tx);
      return tx.appointment.create({
        data: {
          patientId,
          scheduledAt,
          symptoms: data.symptoms,
          severity: data.severity,
          duration: data.duration,
          notes: data.notes,
          status: 'PENDING_PAYMENT',
          reservationExpiresAt,
          queueNumber,
        },
        include: {
          patient: {
            select: { id: true, fullName: true, phone: true, avatarUrl: true },
          },
          payment: true,
        },
      });
    });

    // Doctor is notified only after payment succeeds (see paymentService).
    return {
      ...appointment,
      consultationFee,
      reservationExpiresAt,
    };
  },

  /**
   * Expire unpaid reservations whose hold window has elapsed.
   * Returns the number of appointments expired.
   */
  expireUnpaidReservations: async (): Promise<number> => {
    const now = new Date();
    const expired = await prisma.appointment.findMany({
      where: {
        status: 'PENDING_PAYMENT',
        OR: [
          { reservationExpiresAt: { lte: now } },
          { reservationExpiresAt: null, createdAt: { lte: new Date(now.getTime() - RESERVATION_TTL_MS) } },
        ],
      },
      select: { id: true },
    });

    if (expired.length === 0) return 0;

    const ids = expired.map((a) => a.id);

    await prisma.$transaction([
      prisma.appointment.updateMany({
        where: { id: { in: ids } },
        data: { status: 'EXPIRED', reservationExpiresAt: null },
      }),
      prisma.payment.updateMany({
        where: {
          appointmentId: { in: ids },
          status: 'PENDING',
        },
        data: { status: 'EXPIRED' },
      }),
    ]);

    return ids.length;
  },

  getMyAppointments: async (patientId: string) => {
    return prisma.appointment.findMany({
      where: { patientId },
      include: {
        payment: true,
        prescription: { include: { medications: true } },
        review: { select: { id: true } },
      },
      orderBy: { scheduledAt: 'desc' },
    });
  },

  getPendingAppointments: async () => {
    return prisma.appointment.findMany({
      where: {
        status: 'PENDING',
        payment: { status: 'SUCCESS' },
      },
      include: {
        patient: { select: { id: true, fullName: true, phone: true, avatarUrl: true } },
        payment: true,
      },
      orderBy: { scheduledAt: 'asc' },
    });
  },

  getAllAppointments: async () => {
    return prisma.appointment.findMany({
      include: {
        patient: { select: { id: true, fullName: true, phone: true, avatarUrl: true } },
        payment: true,
        prescription: { include: { medications: true } },
      },
      orderBy: { scheduledAt: 'desc' },
    });
  },

  getAppointmentById: async (
    id: string,
    requesterId: string,
    requesterRole: string,
  ) => {
    const appt = await prisma.appointment.findUnique({
      where: { id },
      include: {
        patient: { select: patientPublicSelect },
        payment: true,
        prescription: { include: { medications: true } },
      },
    });

    if (!appt) throw new Error('Appointment not found.');

    if (requesterRole === 'PATIENT' && appt.patientId !== requesterId) {
      throw new Error('Access denied.');
    }

    return appt;
  },

  approveAppointment: async (id: string) => {
    const appt = await prisma.appointment.findUnique({
      where: { id },
      include: {
        patient: { select: { fullName: true, fcmToken: true, email: true } },
        payment: { select: { status: true } },
      },
    });

    if (!appt) throw new Error('Appointment not found.');
    if (appt.status !== 'PENDING') {
      throw new Error('Only pending appointments can be approved.');
    }
    if (appt.payment?.status !== 'SUCCESS') {
      throw new Error('Payment must be completed before approval.');
    }

    const doctor = await prisma.user.findFirst({
      where: { role: 'DOCTOR' },
      select: { fullName: true },
    });

    const updated = await prisma.appointment.update({
      where: { id },
      data: { status: 'APPROVED' },
      include: {
        patient: { select: patientPublicSelect },
        payment: true,
        prescription: { include: { medications: true } },
      },
    });

    const scheduledStr = new Date(appt.scheduledAt).toLocaleString();
    const doctorName = doctor?.fullName ?? 'Xaadle';

    if (appt.patient.email) {
      sendAppointmentConfirmationEmail(
        appt.patient.email,
        appt.patient.fullName,
        scheduledStr,
        doctorName,
      ).catch(() => {});
    }

    const oneHourBefore =
      appt.scheduledAt.getTime() - Date.now() - 60 * 60 * 1000;
    if (oneHourBefore > 0 && appt.patient.email) {
      setTimeout(() => {
        sendAppointmentReminderEmail(
          appt.patient.email!,
          appt.patient.fullName,
          scheduledStr,
          60,
        ).catch(() => {});
      }, oneHourBefore);
    }

    if (appt.patient.fcmToken) {
      sendPushNotification({
        token: appt.patient.fcmToken,
        title: FcmTitles.APPOINTMENT_APPROVED,
        body: `Your appointment on ${scheduledStr} has been approved!`,
        data: { appointmentId: id, type: 'APPOINTMENT_APPROVED' },
      });
    }

    const notification = await createNotification({
      userId: appt.patientId,
      appointmentId: id,
      title: FcmTitles.APPOINTMENT_APPROVED,
      body: `Your appointment on ${scheduledStr} has been approved!`,
    });

    try {
      getIO().to(userRoom(appt.patientId)).emit('appointment:approved', {
        appointmentId: id,
        scheduledAt: appt.scheduledAt.toISOString(),
      });
    } catch (_) {}

    emitRealtimeNotification({
      id: notification.id,
      userId: appt.patientId,
      appointmentId: id,
      title: notification.title,
      body: notification.body,
      type: 'APPOINTMENT_APPROVED',
      createdAt: notification.createdAt.toISOString(),
      data: { scheduledAt: appt.scheduledAt.toISOString() },
    });

    return updated;
  },

  declineAppointment: async (id: string) => {
    const appt = await prisma.appointment.findUnique({
      where: { id },
      include: {
        patient: { select: { fullName: true, fcmToken: true } },
        payment: { select: { status: true, amount: true } },
      },
    });

    if (!appt) throw new Error('Appointment not found.');
    if (!['PENDING', 'APPROVED'].includes(appt.status)) {
      throw new Error('Only pending or approved appointments can be declined.');
    }

    const updated = await prisma.appointment.update({
      where: { id },
      data: { status: 'DECLINED' },
      include: {
        patient: { select: patientPublicSelect },
        payment: true,
        prescription: { include: { medications: true } },
      },
    });

    const scheduledStr = new Date(appt.scheduledAt).toLocaleString();
    const declineMessage = buildDeclineMessage(scheduledStr, appt.payment);

    if (appt.patient.fcmToken) {
      sendPushNotification({
        token: appt.patient.fcmToken,
        title: FcmTitles.APPOINTMENT_DECLINED,
        body: declineMessage,
        data: { appointmentId: id, type: 'APPOINTMENT_DECLINED' },
      });
    }

    const notification = await createNotification({
      userId: appt.patientId,
      appointmentId: id,
      title: FcmTitles.APPOINTMENT_DECLINED,
      body: declineMessage,
    });

    try {
      getIO().to(userRoom(appt.patientId)).emit('appointment:declined', {
        appointmentId: id,
        message: declineMessage,
      });
    } catch (_) {}

    emitRealtimeNotification({
      id: notification.id,
      userId: appt.patientId,
      appointmentId: id,
      title: notification.title,
      body: notification.body,
      type: 'APPOINTMENT_DECLINED',
      createdAt: notification.createdAt.toISOString(),
    });

    if (appt.payment?.status === 'SUCCESS') {
      paymentService
        .refundPayment(id, { skipNotification: true })
        .catch((err) =>
          console.error(`Auto-refund failed for appointment ${id}:`, err),
        );
    }

    notifyWaitlistForFreedSlot(appt.scheduledAt).catch((err) =>
      console.error(`Waitlist notify failed for appointment ${id}:`, err),
    );

    return updated;
  },

  cancelAppointment: async (
    id: string,
    patientId: string,
    data: CancelAppointmentInput = {},
  ) => {
    const appt = await prisma.appointment.findUnique({
      where: { id },
      include: {
        patient: { select: { fullName: true } },
      },
    });

    if (!appt) throw new Error('Appointment not found.');
    if (appt.patientId !== patientId) throw new Error('Access denied.');
    if (!['PENDING_PAYMENT', 'PENDING', 'APPROVED'].includes(appt.status)) {
      throw new Error('Only pending or approved appointments can be cancelled.');
    }

    const updated = await prisma.appointment.update({
      where: { id },
      data: {
        status: 'CANCELLED',
        cancellationReason: data.reason,
        reservationExpiresAt: null,
      },
    });

    if (appt.status === 'PENDING_PAYMENT') {
      await prisma.payment.updateMany({
        where: { appointmentId: id, status: 'PENDING' },
        data: { status: 'CANCELLED' },
      });
    }

    const scheduledStr = new Date(appt.scheduledAt).toLocaleString();
    const reasonSuffix = data.reason ? ` Reason: ${data.reason}` : '';

    // Notify doctor (fire and forget)
    (async () => {
      const doctor = await prisma.user.findFirst({
        where: { role: 'DOCTOR' },
        select: { id: true, fcmToken: true },
      });
      if (!doctor) return;

      if (doctor.fcmToken) {
        sendPushNotification({
          token: doctor.fcmToken,
          title: FcmTitles.APPOINTMENT_CANCELLED,
          body: `Appointment with ${appt.patient.fullName} on ${scheduledStr} was cancelled.${reasonSuffix}`,
          data: { appointmentId: id, type: 'APPOINTMENT_CANCELLED' },
        });
      }

      createNotification({
        userId: doctor.id,
        appointmentId: id,
        title: FcmTitles.APPOINTMENT_CANCELLED,
        body: `Appointment with ${appt.patient.fullName} on ${scheduledStr} was cancelled.${reasonSuffix}`,
      });

      try {
        getIO().to(userRoom(doctor.id)).emit('appointment:cancelled', {
          appointmentId: id,
          patientName: appt.patient.fullName,
        });
      } catch (_) {}
    })();

    notifyWaitlistForFreedSlot(appt.scheduledAt).catch((err) =>
      console.error(`Waitlist notify failed for appointment ${id}:`, err),
    );

    return updated;
  },

  completeAppointment: async (id: string) => {
    const appt = await prisma.appointment.findUnique({ where: { id } });

    if (!appt) throw new Error('Appointment not found.');
    if (appt.status !== 'APPROVED') {
      throw new Error('Only approved appointments can be marked as completed.');
    }

    return prisma.appointment.update({
      where: { id },
      data: { status: 'COMPLETED', completedAt: new Date() },
    });
  },

  rescheduleAppointment: async (
    id: string,
    patientId: string,
    data: RescheduleAppointmentInput,
  ) => {
    const appt = await prisma.appointment.findUnique({ where: { id } });

    if (!appt) throw new Error('Appointment not found.');
    if (appt.patientId !== patientId) throw new Error('Access denied.');
    if (!['PENDING', 'APPROVED'].includes(appt.status)) {
      throw new Error('Only pending or approved appointments can be rescheduled.');
    }

    const newScheduledAt = new Date(data.scheduledAt);

    const conflict = await prisma.appointment.findFirst({
      where: {
        scheduledAt: newScheduledAt,
        ...holdsSlotWhere(),
        NOT: { id },
      },
    });
    if (conflict) throw new Error('This time slot is already booked.');

    const updated = await prisma.appointment.update({
      where: { id },
      data: { scheduledAt: newScheduledAt, status: 'PENDING' },
    });

    const newScheduledStr = newScheduledAt.toLocaleString();

    // Notify doctor (fire and forget)
    (async () => {
      const doctor = await prisma.user.findFirst({
        where: { role: 'DOCTOR' },
        select: { id: true, fcmToken: true },
      });
      if (!doctor) return;

      if (doctor.fcmToken) {
        sendPushNotification({
          token: doctor.fcmToken,
          title: FcmTitles.APPOINTMENT_RESCHEDULED,
          body: `Appointment rescheduled to ${newScheduledStr}.`,
          data: { appointmentId: id, type: 'APPOINTMENT_RESCHEDULED' },
        });
      }

      createNotification({
        userId: doctor.id,
        appointmentId: id,
        title: FcmTitles.APPOINTMENT_RESCHEDULED,
        body: `Appointment rescheduled to ${newScheduledStr}.`,
      });

      try {
        getIO().to(userRoom(doctor.id)).emit('appointment:rescheduled', {
          appointmentId: id,
          scheduledAt: newScheduledAt.toISOString(),
        });
      } catch (_) {}
    })();

    return updated;
  },
};
