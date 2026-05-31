import prisma from "../config/prisma";

interface CreateNotificationInput {
  userId: string;
  appointmentId?: string;
  title: string;
  body: string;
}

export const notificationService = {
  createNotification: async (data: CreateNotificationInput) => {
    return prisma.notification.create({ data });
  },

  getNotifications: async (userId: string) => {
    return prisma.notification.findMany({
      where: { userId },
      orderBy: { createdAt: "desc" },
      take: 50,
    });
  },

  markAllRead: async (userId: string) => {
    return prisma.notification.updateMany({
      where: { userId, isRead: false },
      data: { isRead: true },
    });
  },

  markOneRead: async (id: string, userId: string) => {
    const notification = await prisma.notification.findUnique({ where: { id } });
    if (!notification) throw new Error('Notification not found.');
    if (notification.userId !== userId) throw new Error('Access denied.');
    return prisma.notification.update({ where: { id }, data: { isRead: true } });
  },
};

export const createNotification = notificationService.createNotification;
