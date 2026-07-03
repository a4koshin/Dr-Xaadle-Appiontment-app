import { z } from 'zod';
import prisma from '../config/prisma';

export const JoinWaitlistSchema = z.object({
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  notes: z.string().trim().max(500).optional(),
});

function parseWaitDate(dateStr: string): Date {
  return new Date(`${dateStr}T00:00:00.000Z`);
}

export const waitlistService = {
  join: async (patientId: string, dateStr: string, notes?: string) => {
    const waitDate = parseWaitDate(dateStr);

    const existing = await prisma.slotWaitlist.findUnique({
      where: { patientId_waitDate: { patientId, waitDate } },
    });

    if (existing && existing.status !== 'CANCELLED') {
      throw new Error('You are already on the waitlist for this date.');
    }

    if (existing?.status === 'CANCELLED') {
      return prisma.slotWaitlist.update({
        where: { id: existing.id },
        data: { status: 'WAITING', notifiedAt: null, notes },
      });
    }

    return prisma.slotWaitlist.create({
      data: { patientId, waitDate, notes },
    });
  },

  leave: async (patientId: string, dateStr: string) => {
    const waitDate = parseWaitDate(dateStr);

    const entry = await prisma.slotWaitlist.findUnique({
      where: { patientId_waitDate: { patientId, waitDate } },
    });

    if (!entry) throw new Error('Waitlist entry not found.');

    return prisma.slotWaitlist.update({
      where: { id: entry.id },
      data: { status: 'CANCELLED' },
    });
  },

  getStatus: async (patientId: string, dateStr: string) => {
    const waitDate = parseWaitDate(dateStr);
    const entry = await prisma.slotWaitlist.findUnique({
      where: { patientId_waitDate: { patientId, waitDate } },
    });

    return {
      onWaitlist: entry != null && entry.status !== 'CANCELLED',
      status: entry?.status ?? null,
    };
  },

  getMyWaitlist: async (patientId: string) => {
    return prisma.slotWaitlist.findMany({
      where: {
        patientId,
        status: { in: ['WAITING', 'NOTIFIED'] },
      },
      orderBy: { waitDate: 'asc' },
    });
  },
};
