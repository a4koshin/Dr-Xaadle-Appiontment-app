import prisma from "../config/prisma";

export const homeService = {
  getPatientHome: async (patientId: string) => {
    const now = new Date();

    const upcomingAppointment = await prisma.appointment.findFirst({
      where: {
        patientId,
        status: "APPROVED",
        scheduledAt: { gte: now },
      },
      orderBy: { scheduledAt: "asc" },
      include: { payment: true },
    });

    const lastPrescription = await prisma.prescription.findFirst({
      where: { appointment: { patientId } },
      orderBy: { createdAt: "desc" },
      include: {
        medications: true,
        appointment: { select: { scheduledAt: true } },
      },
    });

    const unreadCount = await prisma.notification.count({
      where: { userId: patientId, isRead: false },
    });

    const countdownMs = upcomingAppointment
      ? upcomingAppointment.scheduledAt.getTime() - now.getTime()
      : null;

    return {
      upcomingAppointment,
      countdownMs,
      lastPrescription,
      unreadNotificationCount: unreadCount,
    };
  },

  getDoctorHome: async () => {
    const now = new Date();

    const startOfDay = new Date(now);
    startOfDay.setHours(0, 0, 0, 0);

    const endOfDay = new Date(now);
    endOfDay.setHours(23, 59, 59, 999);

    const [pendingCount, confirmedToday, completedToday, dailyEarnings] =
      await Promise.all([
        prisma.appointment.count({
          where: {
            status: "PENDING",
            payment: { status: "SUCCESS" },
          },
        }),
        prisma.appointment.count({
          where: {
            status: "APPROVED",
            scheduledAt: { gte: startOfDay, lte: endOfDay },
          },
        }),
        prisma.appointment.count({
          where: {
            status: "COMPLETED",
            updatedAt: { gte: startOfDay, lte: endOfDay },
          },
        }),
        prisma.payment.aggregate({
          _sum: { amount: true },
          where: {
            status: "SUCCESS",
            paidAt: { gte: startOfDay, lte: endOfDay },
          },
        }),
      ]);

    const todayAppointments = await prisma.appointment.findMany({
      where: {
        status: { in: ["APPROVED", "PENDING"] },
        scheduledAt: { gte: startOfDay, lte: endOfDay },
      },
      include: {
        patient: { select: { id: true, fullName: true, phone: true } },
        payment: true,
      },
      orderBy: { scheduledAt: "asc" },
    });

    return {
      stats: {
        pendingCount,
        confirmedToday,
        completedToday,
        dailyEarnings: dailyEarnings._sum.amount ?? 0,
      },
      todayAppointments,
    };
  },
};
