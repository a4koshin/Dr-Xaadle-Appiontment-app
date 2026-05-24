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
    });

    if (!appt) throw new Error("Appointment not found.");
    if (appt.status !== "APPROVED") {
      throw new Error("Appointment is not approved for calling.");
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
    const privilegeExpire =
      Math.floor(Date.now() / 1000) + TOKEN_EXPIRY_SECONDS;

    const token = RtcTokenBuilder.buildTokenWithUid(
      env.AGORA_APP_ID,
      env.AGORA_APP_CERT,
      channelName,
      uid,
      role,
      tokenExpire,
      privilegeExpire,
    );

    return {
      appId: env.AGORA_APP_ID,
      channel: channelName,
      token,
      uid,
      expiresAt: tokenExpire,
    };
  },
};
