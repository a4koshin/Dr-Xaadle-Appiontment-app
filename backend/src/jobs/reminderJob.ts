import cron from 'node-cron';
import prisma from '../config/prisma';
import { sendPushNotification, FcmTitles } from '../lib/fcm';
import { sendAppointmentReminderEmail, sendDoctorReminderEmail } from '../lib/email';
import { getIO } from '../config/socket';
import { createNotification } from '../services/notificationService';

export const startReminderJobs = (): void => {
  // 1-hour reminder — runs every 5 min
  cron.schedule('*/5 * * * *', async () => {
    try {
      const now = new Date();
      const from = new Date(now.getTime() + 55 * 60 * 1000);
      const to = new Date(now.getTime() + 65 * 60 * 1000);

      const appointments = await prisma.appointment.findMany({
        where: {
          status: 'APPROVED',
          scheduledAt: { gte: from, lte: to },
          reminded1h: null,
        },
        include: {
          patient: {
            select: { id: true, fullName: true, email: true, fcmToken: true },
          },
        },
      });

      if (appointments.length === 0) return;

      const doctor = await prisma.user.findFirst({
        where: { role: 'DOCTOR' },
        select: { id: true, email: true, fcmToken: true },
      });

      for (const appt of appointments) {
        const scheduledStr = new Date(appt.scheduledAt).toLocaleString();
        const patientName = appt.patient.fullName;
        const patientBody = `Your appointment is in about 1 hour — ${scheduledStr}`;
        const doctorBody = `Appointment with ${patientName} is in about 1 hour — ${scheduledStr}`;

        if (appt.patient.fcmToken) {
          sendPushNotification({
            token: appt.patient.fcmToken,
            title: FcmTitles.REMINDER_1H,
            body: patientBody,
            data: { appointmentId: appt.id, type: 'REMINDER_1H' },
          });
        }

        if (doctor?.fcmToken) {
          sendPushNotification({
            token: doctor.fcmToken,
            title: FcmTitles.REMINDER_1H,
            body: doctorBody,
            data: { appointmentId: appt.id, type: 'REMINDER_1H' },
          });
        }

        if (appt.patient.email) {
          sendAppointmentReminderEmail(
            appt.patient.email,
            patientName,
            scheduledStr,
            60,
          ).catch(() => {});
        }

        if (doctor?.email) {
          sendDoctorReminderEmail(
            doctor.email,
            patientName,
            scheduledStr,
            60,
          ).catch(() => {});
        }

        try {
          getIO()
            .to(appt.patient.id)
            .emit('appointment:reminder', { appointmentId: appt.id, minutesBefore: 60 });
          if (doctor) {
            getIO()
              .to(doctor.id)
              .emit('appointment:reminder', { appointmentId: appt.id, minutesBefore: 60 });
          }
        } catch (_) {}

        createNotification({
          userId: appt.patient.id,
          appointmentId: appt.id,
          title: FcmTitles.REMINDER_1H,
          body: patientBody,
        });

        if (doctor) {
          createNotification({
            userId: doctor.id,
            appointmentId: appt.id,
            title: FcmTitles.REMINDER_1H,
            body: doctorBody,
          });
        }

        await prisma.appointment.update({
          where: { id: appt.id },
          data: { reminded1h: now },
        });
      }
    } catch (err) {
      console.error('[ReminderJob 1h]', err);
    }
  });

  // 15-minute reminder — runs every 5 min
  cron.schedule('*/5 * * * *', async () => {
    try {
      const now = new Date();
      const from = new Date(now.getTime() + 10 * 60 * 1000);
      const to = new Date(now.getTime() + 20 * 60 * 1000);

      const appointments = await prisma.appointment.findMany({
        where: {
          status: 'APPROVED',
          scheduledAt: { gte: from, lte: to },
          reminded15m: null,
        },
        include: {
          patient: {
            select: { id: true, fullName: true, email: true, fcmToken: true },
          },
        },
      });

      if (appointments.length === 0) return;

      const doctor = await prisma.user.findFirst({
        where: { role: 'DOCTOR' },
        select: { id: true, email: true, fcmToken: true },
      });

      for (const appt of appointments) {
        const patientName = appt.patient.fullName;
        const body = 'Your appointment starts in about 15 minutes. Be ready.';

        if (appt.patient.fcmToken) {
          sendPushNotification({
            token: appt.patient.fcmToken,
            title: FcmTitles.REMINDER_15M,
            body,
            data: { appointmentId: appt.id, type: 'REMINDER_15M' },
          });
        }

        if (doctor?.fcmToken) {
          sendPushNotification({
            token: doctor.fcmToken,
            title: FcmTitles.REMINDER_15M,
            body,
            data: { appointmentId: appt.id, type: 'REMINDER_15M' },
          });
        }

        try {
          getIO()
            .to(appt.patient.id)
            .emit('appointment:reminder', { appointmentId: appt.id, minutesBefore: 15 });
          if (doctor) {
            getIO()
              .to(doctor.id)
              .emit('appointment:reminder', { appointmentId: appt.id, minutesBefore: 15 });
          }
        } catch (_) {}

        createNotification({
          userId: appt.patient.id,
          appointmentId: appt.id,
          title: FcmTitles.REMINDER_15M,
          body,
        });

        if (doctor) {
          createNotification({
            userId: doctor.id,
            appointmentId: appt.id,
            title: FcmTitles.REMINDER_15M,
            body,
          });
        }

        await prisma.appointment.update({
          where: { id: appt.id },
          data: { reminded15m: now },
        });
      }
    } catch (err) {
      console.error('[ReminderJob 15m]', err);
    }
  });

  // Auto-complete stale approved appointments — runs every 15 min
  cron.schedule('*/15 * * * *', async () => {
    try {
      const cutoff = new Date(Date.now() - 60 * 60 * 1000);

      const stale = await prisma.appointment.findMany({
        where: {
          status: 'APPROVED',
          scheduledAt: { lt: cutoff },
        },
        select: { id: true },
      });

      for (const appt of stale) {
        await prisma.appointment.update({
          where: { id: appt.id },
          data: { status: 'COMPLETED', completedAt: new Date() },
        });
        console.log(`[AutoComplete] Completed appointment ${appt.id}`);
      }
    } catch (err) {
      console.error('[AutoComplete]', err);
    }
  });
};
