import { z } from "zod";
import prisma from "../config/prisma";
import { sendPushNotification, FcmTitles } from "../lib/fcm";
import { createNotification } from "./notificationService";
import { getIO } from "../config/socket";
import { userRoom } from "../socket/roomUtils";
import { emitRealtimeNotification } from "../lib/realtimeNotification";

export const MedicationSchema = z.object({
  name: z.string().min(1).max(200),
  dosage: z.string().min(1).max(100),
  frequency: z.string().min(1).max(100),
  duration: z.string().min(1).max(100),
  notes: z.string().max(500).optional(),
});

export const CreatePrescriptionSchema = z.object({
  diagnosis: z.string().min(5).max(2000),
  instructions: z.string().max(2000).optional(),
  medications: z.array(MedicationSchema).min(1),
});

export type CreatePrescriptionInput = z.infer<typeof CreatePrescriptionSchema>;

export const prescriptionService = {
  createPrescription: async (
    appointmentId: string,
    data: CreatePrescriptionInput,
  ) => {
    const appt = await prisma.appointment.findUnique({
      where: { id: appointmentId },
      include: {
        patient: { select: { id: true, fullName: true, fcmToken: true } },
      },
    });

    if (!appt) throw new Error("Appointment not found.");
    if (appt.status !== "APPROVED" && appt.status !== "COMPLETED") {
      throw new Error(
        "Can only prescribe for approved or completed appointments.",
      );
    }

    const existing = await prisma.prescription.findUnique({
      where: { appointmentId },
    });
    if (existing) {
      throw new Error("Prescription already issued for this appointment.");
    }

    const prescription = await prisma.prescription.create({
      data: {
        appointmentId,
        diagnosis: data.diagnosis,
        instructions: data.instructions,
        medications: { create: data.medications },
      },
      include: { medications: true },
    });

    // Mark appointment as completed (keep original completedAt if already set)
    await prisma.appointment.update({
      where: { id: appointmentId },
      data: {
        status: "COMPLETED",
        completedAt: appt.completedAt ?? new Date(),
      },
    });

    // Fire and forget
    if (appt.patient.fcmToken) {
      sendPushNotification({
        token: appt.patient.fcmToken,
        title: FcmTitles.PRESCRIPTION_READY,
        body: "Your prescription is ready. Open the app to view and download it.",
        data: { appointmentId, type: "PRESCRIPTION_READY" },
      });
    }

    const notification = await createNotification({
      userId: appt.patient.id,
      appointmentId,
      title: FcmTitles.PRESCRIPTION_READY,
      body: "Your prescription is ready. Open the app to view and download it.",
    });

    try {
      getIO().to(userRoom(appt.patient.id)).emit('prescription:ready', {
        appointmentId,
        prescriptionId: prescription.id,
      });
    } catch (_) {}

    emitRealtimeNotification({
      id: notification.id,
      userId: appt.patient.id,
      appointmentId,
      title: notification.title,
      body: notification.body,
      type: "PRESCRIPTION_READY",
      createdAt: notification.createdAt.toISOString(),
      data: { prescriptionId: prescription.id },
    });

    return prescription;
  },

  getPrescriptionForPdf: async (appointmentId: string, requesterId: string) => {
    const appt = await prisma.appointment.findUnique({
      where: { id: appointmentId },
      include: { patient: { select: { fullName: true } } },
    });
    if (!appt) throw new Error("Appointment not found.");
    if (appt.patientId !== requesterId) throw new Error("Access denied.");

    const prescription = await prisma.prescription.findUnique({
      where: { appointmentId },
      include: { medications: true },
    });
    if (!prescription) throw new Error("No prescription found for this appointment.");

    return {
      prescription,
      patientName: appt.patient.fullName,
      scheduledAt: appt.scheduledAt,
    };
  },

  getPrescription: async (
    appointmentId: string,
    requesterId: string,
    requesterRole: string,
  ) => {
    const appt = await prisma.appointment.findUnique({
      where: { id: appointmentId },
    });
    if (!appt) throw new Error("Appointment not found.");

    if (requesterRole === "PATIENT" && appt.patientId !== requesterId) {
      throw new Error("Access denied.");
    }

    const prescription = await prisma.prescription.findUnique({
      where: { appointmentId },
      include: {
        medications: true,
        appointment: {
          include: {
            patient: { select: { fullName: true, phone: true } },
          },
        },
      },
    });

    if (!prescription) {
      throw new Error("No prescription found for this appointment.");
    }

    return prescription;
  },
};
