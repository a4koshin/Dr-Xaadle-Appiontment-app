import { z } from 'zod';
import prisma from '../config/prisma';
import { sendPushNotification } from '../lib/fcm';
import { createNotification } from './notificationService';
import { getIO } from '../config/socket';
import { userRoom } from '../socket/roomUtils';

export const CreateRenewalSchema = z.object({
  prescriptionId: z.string().min(1),
  patientNote: z.string().max(1000).optional(),
});

export const RespondRenewalSchema = z
  .object({
    doctorNote: z.string().max(1000).optional(),
  })
  .optional();

export const prescriptionRenewalService = {
  createRequest: async (
    patientId: string,
    prescriptionId: string,
    patientNote?: string,
  ) => {
    const prescription = await prisma.prescription.findUnique({
      where: { id: prescriptionId },
      include: { appointment: { select: { patientId: true } } },
    });

    if (!prescription) throw new Error('Prescription not found.');
    if (prescription.appointment.patientId !== patientId) {
      throw new Error('Access denied.');
    }

    const existing = await prisma.prescriptionRenewalRequest.findFirst({
      where: {
        patientId,
        sourcePrescriptionId: prescriptionId,
        status: 'PENDING',
      },
    });
    if (existing) throw new Error('You already have a pending renewal for this prescription.');

    const request = await prisma.prescriptionRenewalRequest.create({
      data: {
        patientId,
        sourcePrescriptionId: prescriptionId,
        patientNote,
      },
      include: {
        sourcePrescription: { include: { medications: true } },
        patient: { select: { fullName: true } },
      },
    });

    const doctor = await prisma.user.findFirst({
      where: { role: 'DOCTOR' },
      select: { id: true, fcmToken: true },
    });

    if (doctor) {
      const body = `${request.patient.fullName} requested a prescription renewal.`;
      createNotification({
        userId: doctor.id,
        title: 'Prescription Renewal Request',
        body,
      });
      if (doctor.fcmToken) {
        sendPushNotification({
          token: doctor.fcmToken,
          title: 'Prescription Renewal Request',
          body,
          data: { type: 'RENEWAL_REQUEST', requestId: request.id },
        });
      }
      try {
        getIO().to(userRoom(doctor.id)).emit('renewal:request', { requestId: request.id });
      } catch (_) {}
    }

    return request;
  },

  getMyRequests: async (patientId: string) => {
    return prisma.prescriptionRenewalRequest.findMany({
      where: { patientId },
      include: {
        sourcePrescription: {
          include: { medications: true, appointment: true },
        },
      },
      orderBy: { createdAt: 'desc' },
    });
  },

  getPendingForDoctor: async () => {
    return prisma.prescriptionRenewalRequest.findMany({
      where: { status: 'PENDING' },
      include: {
        patient: { select: { id: true, fullName: true, phone: true, avatarUrl: true } },
        sourcePrescription: { include: { medications: true } },
      },
      orderBy: { createdAt: 'asc' },
    });
  },

  approve: async (requestId: string, doctorNote?: string) => {
    const request = await prisma.prescriptionRenewalRequest.findUnique({
      where: { id: requestId },
      include: {
        sourcePrescription: { include: { medications: true } },
        patient: { select: { id: true, fcmToken: true, fullName: true } },
      },
    });

    if (!request) throw new Error('Renewal request not found.');
    if (request.status !== 'PENDING') throw new Error('Request is no longer pending.');

    const renewalAppt = await prisma.appointment.create({
      data: {
        patientId: request.patientId,
        scheduledAt: new Date(),
        symptoms: 'Prescription renewal',
        severity: 1,
        duration: 'Renewal',
        notes: request.patientNote,
        status: 'COMPLETED',
      },
    });

    const prescription = await prisma.prescription.create({
      data: {
        appointmentId: renewalAppt.id,
        diagnosis: `${request.sourcePrescription.diagnosis} (Renewal)`,
        instructions: request.sourcePrescription.instructions,
        medications: {
          create: request.sourcePrescription.medications.map((m) => ({
            name: m.name,
            dosage: m.dosage,
            frequency: m.frequency,
            duration: m.duration,
            notes: m.notes,
          })),
        },
      },
      include: { medications: true },
    });

    const updated = await prisma.prescriptionRenewalRequest.update({
      where: { id: requestId },
      data: {
        status: 'APPROVED',
        doctorNote,
        renewedAppointmentId: renewalAppt.id,
      },
    });

    const body = 'Your prescription renewal was approved. View it in History.';
    createNotification({
      userId: request.patientId,
      appointmentId: renewalAppt.id,
      title: 'Renewal Approved',
      body,
    });
    if (request.patient.fcmToken) {
      sendPushNotification({
        token: request.patient.fcmToken,
        title: 'Renewal Approved',
        body,
        data: { appointmentId: renewalAppt.id, type: 'RENEWAL_APPROVED' },
      });
    }

    return { request: updated, prescription, appointmentId: renewalAppt.id };
  },

  decline: async (requestId: string, doctorNote?: string) => {
    const request = await prisma.prescriptionRenewalRequest.findUnique({
      where: { id: requestId },
      include: { patient: { select: { id: true, fcmToken: true } } },
    });

    if (!request) throw new Error('Renewal request not found.');
    if (request.status !== 'PENDING') throw new Error('Request is no longer pending.');

    const updated = await prisma.prescriptionRenewalRequest.update({
      where: { id: requestId },
      data: { status: 'DECLINED', doctorNote },
    });

    const body = doctorNote
      ? `Your renewal request was declined. Note: ${doctorNote}`
      : 'Your prescription renewal request was declined.';

    createNotification({
      userId: request.patientId,
      title: 'Renewal Declined',
      body,
    });
    if (request.patient.fcmToken) {
      sendPushNotification({
        token: request.patient.fcmToken,
        title: 'Renewal Declined',
        body,
        data: { type: 'RENEWAL_DECLINED', requestId },
      });
    }

    return updated;
  },
};
