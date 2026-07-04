import prisma from "../config/prisma";

export const homeService = {
  getPatientHome: async (patientId: string) => {
    const now = new Date();
    const graceStart = new Date(now.getTime() - 24 * 60 * 60 * 1000);
    const stalePendingCutoff = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);

    let upcomingAppointment = await prisma.appointment.findFirst({
      where: {
        patientId,
        status: { in: ["PENDING", "APPROVED"] },
        scheduledAt: { gte: now },
      },
      orderBy: { scheduledAt: "asc" },
      include: { payment: true },
    });

    if (!upcomingAppointment) {
      upcomingAppointment = await prisma.appointment.findFirst({
        where: {
          patientId,
          OR: [
            {
              status: "PENDING",
              scheduledAt: { gte: stalePendingCutoff },
            },
            {
              status: "APPROVED",
              scheduledAt: { gte: graceStart },
            },
          ],
        },
        orderBy: { scheduledAt: "desc" },
        include: { payment: true },
      });
    }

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

    const [
      pendingCount,
      confirmedToday,
      completedToday,
      dailyEarnings,
      distinctPatients,
    ] = await Promise.all([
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
      prisma.appointment.findMany({
        distinct: ["patientId"],
        select: { patientId: true },
      }),
    ]);

    const todayAppointments = await prisma.appointment.findMany({
      where: {
        status: { in: ["APPROVED", "PENDING"] },
        scheduledAt: { gte: startOfDay },
      },
      include: {
        patient: {
          select: {
            id: true,
            fullName: true,
            phone: true,
            healthProfile: { select: { age: true } },
          },
        },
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
        totalPatients: distinctPatients.length,
      },
      todayAppointments,
    };
  },

  getDoctorEarnings: async (period: "week" | "month" | "all") => {
    const now = new Date();
    let paidAtGte: Date | undefined;

    if (period === "week") {
      paidAtGte = new Date(now);
      paidAtGte.setDate(paidAtGte.getDate() - 7);
    } else if (period === "month") {
      paidAtGte = new Date(now);
      paidAtGte.setMonth(paidAtGte.getMonth() - 1);
    }

    const payments = await prisma.payment.findMany({
      where: {
        status: "SUCCESS",
        paidAt: {
          not: null,
          ...(paidAtGte ? { gte: paidAtGte } : {}),
        },
      },
      include: {
        patient: { select: { fullName: true } },
      },
      orderBy: { paidAt: "desc" },
    });

    const breakdown = payments.map((p) => ({
      date: p.paidAt!,
      amount: p.amount,
      patientName: p.patient.fullName,
    }));

    return {
      totalEarnings: payments.reduce((sum, p) => sum + p.amount, 0),
      appointmentCount: payments.length,
      breakdown,
    };
  },
};
