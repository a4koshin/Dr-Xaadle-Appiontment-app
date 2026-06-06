import { Server, Socket } from "socket.io";
import prisma from "../config/prisma";
import { sendIncomingCallPush } from "../lib/fcm";
import { userRoom } from "./roomUtils";

export const initCallSocket = (io: Server): void => {
  io.on("connection", (socket: Socket) => {
    socket.on("join-user-room", (data: { userId?: string }) => {
      const userId = data?.userId;
      if (!userId) return;
      socket.join(userRoom(userId));
      socket.data.userId = userId;
      console.log(`✅ User ${userId} joined room user:${userId}`);
    });

    // Doctor → patient room
    socket.on("initiate-call", (payload) => {
      const {
        appointmentId,
        patientId,
        doctorName,
        appointmentTime,
        doctorId: payloadDoctorId,
      } = payload ?? {};
      const doctorId =
        (socket.data.userId as string | undefined) ?? payloadDoctorId;

      if (!doctorId || !patientId || !appointmentId) {
        console.warn("[Call] initiate-call rejected — missing fields", {
          doctorId,
          patientId,
          appointmentId,
          socketId: socket.id,
        });
        return;
      }

      const room = userRoom(patientId);
      const socketsInRoom = io.sockets.adapter.rooms.get(room);
      console.log(`Emitting incoming-call to user:${patientId}`);
      console.log(
        `[Call] initiate-call`,
        { appointmentId, doctorId, room, socketsInRoom: socketsInRoom?.size ?? 0 },
      );

      const callPayload = {
        appointmentId,
        doctorName: doctorName ?? "Doctor",
        appointmentTime: appointmentTime ?? "",
        callerId: doctorId,
      };

      io.to(room).emit("incoming-call", callPayload);

      void prisma.user
        .findUnique({
          where: { id: patientId },
          select: { fcmToken: true },
        })
        .then((patient) => {
          if (!patient?.fcmToken) return;
          return sendIncomingCallPush(patient.fcmToken, callPayload);
        })
        .catch((err) => {
          console.error("[Call] incoming call FCM failed:", err);
        });
    });

    // Patient → doctor room
    socket.on("accept-call", (payload) => {
      const { appointmentId, doctorId } = payload ?? {};
      const patientId = socket.data.userId as string | undefined;

      if (!doctorId || !appointmentId) return;

      console.log(
        `[Call] accept-call → ${userRoom(doctorId)}`,
        { appointmentId, patientId },
      );

      io.to(userRoom(doctorId)).emit("call-accepted", {
        appointmentId,
        patientId,
      });
    });

    // Patient → doctor room
    socket.on("reject-call", (payload) => {
      const { appointmentId, doctorId } = payload ?? {};

      if (!doctorId || !appointmentId) return;

      console.log(`[Call] reject-call → ${userRoom(doctorId)}`, { appointmentId });

      io.to(userRoom(doctorId)).emit("call-rejected", { appointmentId });
    });

    // Doctor → patient room (doctor cancelled before patient answered)
    socket.on("cancel-call", (payload) => {
      const { appointmentId, patientId } = payload ?? {};
      const doctorId = socket.data.userId as string | undefined;

      if (!patientId || !appointmentId) return;

      console.log(
        `[Call] cancel-call → ${userRoom(patientId)}`,
        { appointmentId, doctorId },
      );

      io.to(userRoom(patientId)).emit("call-cancelled", {
        appointmentId,
        doctorId,
      });
    });

    // Either party → other user room
    socket.on("end-call", (payload) => {
      const { appointmentId, otherUserId } = payload ?? {};

      if (!otherUserId || !appointmentId) return;

      console.log(
        `[Call] end-call → ${userRoom(otherUserId)}`,
        { appointmentId },
      );

      io.to(userRoom(otherUserId)).emit("call-ended", { appointmentId });
    });
  });
};
