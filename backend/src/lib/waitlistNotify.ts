import prisma from '../config/prisma';
import { sendPushNotification } from './fcm';
import { createNotification } from '../services/notificationService';

export const WAITLIST_ALERT_TITLE = 'Waitlist — Slot Available';

function parseWaitDate(dateStr: string): Date {
  return new Date(`${dateStr}T00:00:00.000Z`);
}

export async function notifyWaitlistForFreedSlot(scheduledAt: Date): Promise<void> {
  const dateStr = scheduledAt.toISOString().split('T')[0];
  const waitDate = parseWaitDate(dateStr);

  const waiters = await prisma.slotWaitlist.findMany({
    where: { waitDate, status: 'WAITING' },
    include: { patient: { select: { id: true, fcmToken: true } } },
    orderBy: { createdAt: 'asc' },
  });

  if (!waiters.length) return;

  const timeStr = scheduledAt.toLocaleString();
  const body = `A slot opened on ${dateStr} (${timeStr}). Book now before it's taken!`;

  for (const entry of waiters) {
    createNotification({
      userId: entry.patientId,
      title: WAITLIST_ALERT_TITLE,
      body,
    });

    if (entry.patient.fcmToken) {
      sendPushNotification({
        token: entry.patient.fcmToken,
        title: WAITLIST_ALERT_TITLE,
        body,
        data: { type: 'WAITLIST_SLOT_OPEN', date: dateStr },
      });
    }

    await prisma.slotWaitlist.update({
      where: { id: entry.id },
      data: { status: 'NOTIFIED', notifiedAt: new Date() },
    });
  }
}
