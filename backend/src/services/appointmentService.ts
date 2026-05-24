import { z } from 'zod';
import prisma from '../config/prisma';
import { sendPushNotification, FcmTitles } from '../lib/fcm';
import { createNotification } from './notificationService';

export const CreateAppointmentSchema = z.object({
  scheduledAt: z.string().datetime(),
  symptoms: z.string().min(5).max(2000),
  severity: z.number().int().min(1).max(10),
  duration: z.string().min(1).max(100),
  notes: z.string().max(1000).optional(),
});

export type CreateAppointmentInput = z.infer<typeof CreateAppointmentSchema>;

export const appointmentService = {
  createAppointment: async (patientId: string, data: CreateAppointmentInput) => {
    const scheduledAt = new Date(data.scheduledAt);

    // Slot conflict — prevent double booking
    const conflict = await prisma.appointment.findFirst({
      where: {
        scheduledAt,
        status: { in: ['PENDING', 'APPROVED'] },
      },
    });
    if (conflict) throw new Error('This time slot is already booked.');

    // Patient already has an active appointment
    const existing = await prisma.appointment.findFirst({
      where: {
        patientId,
        status: { in: ['PENDING', 'APPROVED'] },
      },
    });
    if (existing) throw new Error('You already have an active appointment.');

    return prisma.appointment.create({
      data: {
        patientId,
        scheduledAt,
        symptoms: data.symptoms,
        severity: data.severity,
        duration: data.duration,
        notes: data.notes,
      },
      include: {
        patient: { select: { fullName: true, phone: true } },
      },
    });
  },

  getMyAppointments: async (patientId: string) => {
    return prisma.appointment.findMany({
      where: { patientId },
      include: {
        payment: true,
        prescription: { include: { medications: true } },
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
        patient: { select: { id: true, fullName: true, phone: true } },
        payment: true,
      },
      orderBy: { scheduledAt: 'asc' },
    });
  },

  getAllAppointments: async () => {
    return prisma.appointment.findMany({
      include: {
        patient: { select: { id: true, fullName: true, phone: true } },
        payment: true,
        prescription: { include: { medications: true } },
      },
      orderBy: { scheduledAt: 'desc' },
    });
  },

  getAppointmentById: async (
    id: string,
    requesterId: string,
    requesterRole: string
  ) => {
    const appt = await prisma.appointment.findUnique({
      where: { id },
      include: {
        patient: {
          select: { id: true, fullName: true, phone: true, fcmToken: true },
        },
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
        patient: { select: { fullName: true, fcmToken: true } },
      },
    });

    if (!appt) throw new Error('Appointment not found.');
    if (appt.status !== 'PENDING') {
      throw new Error('Only pending appointments can be approved.');
    }

    const updated = await prisma.appointment.update({
      where: { id },
      data: { status: 'APPROVED' },
    });

    const scheduledStr = new Date(appt.scheduledAt).toLocaleString();

    // Fire and forget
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

    return updated;
  },

  declineAppointment: async (id: string) => {
    const appt = await prisma.appointment.findUnique({
      where: { id },
      include: {
        patient: { select: { fullName: true, fcmToken: true } },
      },
    });

    if (!appt) throw new Error('Appointment not found.');
    if (appt.status !== 'PENDING') {
      throw new Error('Only pending appointments can be declined.');
    }

    const updated = await prisma.appointment.update({
      where: { id },
      data: { status: 'DECLINED' },
    });

    const scheduledStr = new Date(appt.scheduledAt).toLocaleString();

    if (appt.patient.fcmToken) {
      sendPushNotification({
        token: appt.patient.fcmToken,
        title: FcmTitles.APPOINTMENT_DECLINED,
        body: `Your appointment on ${scheduledStr} was declined. Please reschedule.`,
        data: { appointmentId: id, type: 'APPOINTMENT_DECLINED' },
      });
    }

    createNotification({
      userId: appt.patientId,
      appointmentId: id,
      title: FcmTitles.APPOINTMENT_DECLINED,
      body: `Your appointment on ${scheduledStr} was declined. Please reschedule.`,
    });

    return updated;
  },
};