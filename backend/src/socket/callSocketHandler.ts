import { Server, Socket } from "socket.io";
import prisma from "../config/prisma";
import { assertAvCallAllowed, AV_CALL_WINDOW_ENDED_MESSAGE } from "../lib/avCallWindow";
import { sendIncomingCallPush } from "../lib/fcm";
import { userRoom } from "./roomUtils";

function actorId(socket: Socket): string {
  return socket.data.userId as string;
}

function actorRole(socket: Socket): string {
  return socket.data.role as string;
}

export const initCallSocket = (io: Server): void => {
  io.on("connection", (socket: Socket) => {
    socket.on("initiate-call", async (payload) => {
      const { appointmentId, patientId, appointmentTime } = payload ?? {};
      const doctorId = actorId(socket);

      if (!doctorId || !patientId || !appointmentId) {
        console.warn("[Call] initiate-call rejected — missing fields", {
          doctorId,
          patientId,
          appointmentId,
          socketId: socket.id,
        });
        return;
      }

      if (actorRole(socket) !== "DOCTOR") {
        socket.emit("call-error", {
          appointmentId,
          message: "Only a doctor can start this call.",
        });
        return;
      }

      const appointment = await prisma.appointment.findUnique({
        where: { id: appointmentId },
        include: { payment: true },
      });

      if (!appointment) {
        socket.emit("call-error", {
          appointmentId,
          message: "Appointment not found.",
        });
        return;
      }

      if (appointment.patientId !== patientId) {
        socket.emit("call-error", {
          appointmentId,
          message: "Invalid patient for this appointment.",
        });
        return;
      }

      try {
        assertAvCallAllowed(appointment);
      } catch {
        socket.emit("call-error", {
          appointmentId,
          message: AV_CALL_WINDOW_ENDED_MESSAGE,
        });
        return;
      }

      if (!appointment.payment || appointment.payment.status !== "SUCCESS") {
        socket.emit("call-error", {
          appointmentId,
          message: "Payment must be completed before starting a call.",
        });
        return;
      }

      const doctor = await prisma.user.findUnique({
        where: { id: doctorId },
        select: { fullName: true },
      });

      const room = userRoom(patientId);
      const socketsInRoom = io.sockets.adapter.rooms.get(room);
      console.log(
        `[Call] initiate-call`,
        { appointmentId, doctorId, room, socketsInRoom: socketsInRoom?.size ?? 0 },
      );

      const callPayload = {
        appointmentId,
        doctorName: doctor?.fullName ?? "Doctor",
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

    socket.on("accept-call", async (payload) => {
      const { appointmentId, doctorId } = payload ?? {};
      const patientId = actorId(socket);

      if (!doctorId || !appointmentId || !patientId) return;

      const appointment = await prisma.appointment.findUnique({
        where: { id: appointmentId },
        select: { patientId: true },
      });
      if (!appointment || appointment.patientId !== patientId) {
        socket.emit("call-error", {
          appointmentId,
          message: "Access denied.",
        });
        return;
      }

      io.to(userRoom(doctorId)).emit("call-accepted", {
        appointmentId,
        patientId,
      });
    });

    socket.on("reject-call", async (payload) => {
      const { appointmentId, doctorId } = payload ?? {};
      const patientId = actorId(socket);

      if (!doctorId || !appointmentId || !patientId) return;

      const appointment = await prisma.appointment.findUnique({
        where: { id: appointmentId },
        select: { patientId: true },
      });
      if (!appointment || appointment.patientId !== patientId) {
        return;
      }

      io.to(userRoom(doctorId)).emit("call-rejected", { appointmentId });
    });

    socket.on("cancel-call", async (payload) => {
      const { appointmentId, patientId } = payload ?? {};
      const doctorId = actorId(socket);

      if (!patientId || !appointmentId || actorRole(socket) !== "DOCTOR") {
        return;
      }

      const appointment = await prisma.appointment.findUnique({
        where: { id: appointmentId },
        select: { patientId: true },
      });
      if (!appointment || appointment.patientId !== patientId) {
        return;
      }

      io.to(userRoom(patientId)).emit("call-cancelled", {
        appointmentId,
        doctorId,
      });
    });

    socket.on("end-call", async (payload) => {
      const { appointmentId, otherUserId } = payload ?? {};
      const userId = actorId(socket);

      if (!otherUserId || !appointmentId || !userId) return;

      const appointment = await prisma.appointment.findUnique({
        where: { id: appointmentId },
        select: { patientId: true },
      });
      if (!appointment) {
        return;
      }
      const isPatient = appointment.patientId === userId;
      const isDoctor = actorRole(socket) === "DOCTOR";
      if (!isPatient && !isDoctor) {
        return;
      }
      if (isPatient && otherUserId === userId) {
        return;
      }

      io.to(userRoom(otherUserId)).emit("call-ended", { appointmentId });
    });
  });
};
