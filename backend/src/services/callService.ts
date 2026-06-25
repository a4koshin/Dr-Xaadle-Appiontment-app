import pkg from "agora-token";
const { RtcTokenBuilder, RtcRole } = pkg;
import prisma from "../config/prisma";
import { env } from "../config/env";

const TOKEN_EXPIRY_SECONDS = 3600; // 1 hour

export const callService = {
  getCallToken: async (
    appointmentId: string,
    requesterId: string,
    requesterRole: string,
  ) => {
    const appt = await prisma.appointment.findUnique({
      where: { id: appointmentId },
      include: { payment: true },
    });

    if (!appt) throw new Error("Appointment not found.");
    if (appt.status !== "APPROVED") {
      throw new Error("Appointment is not approved for calling.");
    }
    if (!appt.payment || appt.payment.status !== "SUCCESS") {
      throw new Error("Payment must be completed before joining the call.");
    }

    if (requesterRole === "PATIENT" && appt.patientId !== requesterId) {
      throw new Error("Access denied.");
    }

    if (!env.AGORA_APP_ID || !env.AGORA_APP_CERT) {
      throw new Error("Call service is not configured.");
    }

    const channelName = appt.agoraChannel;
    const uid = 0;
    const role = RtcRole.PUBLISHER;
    const tokenExpire = Math.floor(Date.now() / 1000) + TOKEN_EXPIRY_SECONDS;
    const privilegeExpire = Math.floor(Date.now() / 1000) + TOKEN_EXPIRY_SECONDS;

    const token = RtcTokenBuilder.buildTokenWithUid(
      env.AGORA_APP_ID,
      env.AGORA_APP_CERT,
      channelName,
      uid,
      role,
      tokenExpire,
      privilegeExpire,
    );

    // Upsert CallSession; notify the other party when a new call is initiated
    // (no session yet, OR previous session already ended — i.e. a fresh call attempt)
    const existingSession = await prisma.callSession.findUnique({
      where: { appointmentId },
    });

    const isNewCall = !existingSession || existingSession.endedAt !== null;

    await prisma.callSession.upsert({
      where: { appointmentId },
      create: { appointmentId, startedAt: new Date() },
      update: isNewCall
        ? { startedAt: new Date(), endedAt: null, durationSec: null }
        : {},
    });

    return {
      appId: env.AGORA_APP_ID,
      channel: channelName,
      token,
      uid,
      expiresAt: tokenExpire,
    };
  },

  endCall: async (appointmentId: string, requesterId: string, requesterRole: string) => {
    const appt = await prisma.appointment.findUnique({
      where: { id: appointmentId },
    });

    if (!appt) throw new Error("Appointment not found.");

    if (requesterRole === "PATIENT" && appt.patientId !== requesterId) {
      throw new Error("Access denied.");
    }

    const session = await prisma.callSession.findUnique({
      where: { appointmentId },
    });

    if (!session) throw new Error("Call session not found.");
    if (session.endedAt) throw new Error("Call already ended.");

    const endedAt = new Date();
    const durationSec = Math.floor((endedAt.getTime() - session.startedAt.getTime()) / 1000);

    return prisma.callSession.update({
      where: { appointmentId },
      data: { endedAt, durationSec },
    });
  },
};
