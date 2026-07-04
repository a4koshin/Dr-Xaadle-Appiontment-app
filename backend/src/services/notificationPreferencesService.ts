import { z } from 'zod';
import prisma from '../config/prisma';

export const NotificationPreferencesSchema = z
  .object({
    appointmentRemindersSms: z.boolean().optional(),
    appointmentRemindersPush: z.boolean().optional(),
    appointmentRemindersEmail: z.boolean().optional(),
    prescriptionUpdatesSms: z.boolean().optional(),
    prescriptionUpdatesPush: z.boolean().optional(),
    prescriptionUpdatesEmail: z.boolean().optional(),
    marketingMessagesSms: z.boolean().optional(),
    marketingMessagesPush: z.boolean().optional(),
    marketingMessagesEmail: z.boolean().optional(),
  })
  .optional();

export type NotificationPreferencesInput = z.infer<
  typeof NotificationPreferencesSchema
>;

export const notificationPreferencesService = {
  getMyPreferences: async (userId: string) => {
    const existing = await prisma.notificationPreferences.findUnique({
      where: { userId },
    });
    if (existing) return existing;

    return prisma.notificationPreferences.create({
      data: { userId },
    });
  },

  upsertMyPreferences: async (
    userId: string,
    data: NotificationPreferencesInput,
  ) => {
    const safeData = data ?? {};
    return prisma.notificationPreferences.upsert({
      where: { userId },
      create: { userId, ...safeData },
      update: safeData,
    });
  },
};
