import { z } from 'zod';
import prisma from '../config/prisma';
import { sendPushNotification, FcmTitles } from '../lib/fcm';
import {
  sendNewAppointmentEmail,
  sendAppointmentConfirmationEmail,
  sendAppointmentReminderEmail,
} from '../lib/email';
import { createNotification } from './notificationService';
import { getIO } from '../config/socket';
import { userRoom } from '../socket/roomUtils';
import { paymentService } from './paymentService';
import { notifyWaitlistForFreedSlot } from '../lib/waitlistNotify';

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

/** Appointments that block a patient from booking again or hold a time slot. */
const holdsSlotWhere = {
  OR: [
    { status: 'APPROVED' as const },
    {
      status: 'PENDING' as const,
      payment: { status: 'SUCCESS' as const },
    },
  ],
};

async function cancelUnpaidPendingAppointments(patientId: string) {
  await prisma.appointment.updateMany({
    where: {
      patientId,
      status: 'PENDING',
      OR: [
        { payment: { is: null } },
        { payment: { status: { not: 'SUCCESS' } } },
      ],
    },
    data: { status: 'CANCELLED' },
  });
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

    await cancelUnpaidPendingAppointments(patientId);

    const conflict = await prisma.appointment.findFirst({
      where: {
        scheduledAt,
        ...holdsSlotWhere,
      },
    });
    if (conflict) throw new Error('This time slot is already booked.');

    const existing = await prisma.appointment.findFirst({
      where: {
        patientId,
        ...holdsSlotWhere,
      },
    });
    if (existing) throw new Error('You already have an active appointment.');

    const appointment = await prisma.appointment.create({
      data: {
        patientId,
        scheduledAt,
        symptoms: data.symptoms,
        severity: data.severity,
        duration: data.duration,
        notes: data.notes,
      },
      include: {
        patient: { select: { id: true, fullName: true, phone: true, avatarUrl: true } },
      },
    });

    // Notify doctor (fire and forget)
    (async () => {
      try {
        const doctor = await prisma.user.findFirst({
          where: { role: 'DOCTOR' },
          select: { id: true, email: true, fcmToken: true },
        });
        if (!doctor) return;

        const scheduledStr = new Date(scheduledAt).toLocaleString();
        const patientName = appointment.patient.fullName;

        if (doctor.fcmToken) {
          sendPushNotification({
            token: doctor.fcmToken,
            title: FcmTitles.NEW_APPOINTMENT,
            body: `New appointment from ${patientName} on ${scheduledStr}`,
            data: { appointmentId: appointment.id, type: 'NEW_APPOINTMENT' },
          });
        }

        createNotification({
          userId: doctor.id,
          appointmentId: appointment.id,
          title: FcmTitles.NEW_APPOINTMENT,
          body: `New appointment from ${patientName} on ${scheduledStr}`,
        });

        if (doctor.email) {
          await sendNewAppointmentEmail(doctor.email, patientName, scheduledStr);
        }

        try {
          getIO().to(userRoom(doctor.id)).emit('appointment:new', {
            appointmentId: appointment.id,
            patientName,
            scheduledAt: scheduledAt.toISOString(),
          });
        } catch (_) {}
      } catch (err) {
        console.error('Doctor notification failed after booking:', err);
      }
    })();

    return appointment;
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
      },
    });

    if (!appt) throw new Error('Appointment not found.');
    if (appt.status !== 'PENDING') {
      throw new Error('Only pending appointments can be approved.');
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

    createNotification({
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

    createNotification({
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
    if (!['PENDING', 'APPROVED'].includes(appt.status)) {
      throw new Error('Only pending or approved appointments can be cancelled.');
    }

    const updated = await prisma.appointment.update({
      where: { id },
      data: { status: 'CANCELLED', cancellationReason: data.reason },
    });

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
        ...holdsSlotWhere,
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
