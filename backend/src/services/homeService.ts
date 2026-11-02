import prisma from "../config/prisma";

export const homeService = {
  getPatientHome: async (patientId: string) => {
    const now = new Date();

    // Only future pending/approved slots power the home hero card.
    // Once scheduledAt is reached, the client falls back to the carousel.
    const upcomingAppointment = await prisma.appointment.findFirst({
      where: {
        patientId,
        status: { in: ["PENDING_PAYMENT", "PENDING", "APPROVED"] },
        scheduledAt: { gt: now },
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
          OR: [
            { paidAt: { gte: startOfDay, lte: endOfDay } },
            // Older rows may lack paidAt; count when the payment succeeded today.
            {
              paidAt: null,
              updatedAt: { gte: startOfDay, lte: endOfDay },
            },
          ],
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
        // Include the rest of today so an approved visit still appears
        // after its start time (doctor needs Chart / Start).
        scheduledAt: { gte: startOfDay },
      },
      include: {
        patient: {
          select: {
            id: true,
            fullName: true,
            phone: true,
            avatarUrl: true,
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
        // Prisma Decimal must be coerced — JSON often sends it as a string.
        dailyEarnings: Number(dailyEarnings._sum.amount ?? 0),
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
        OR: [
          {
            paidAt: {
              not: null,
              ...(paidAtGte ? { gte: paidAtGte } : {}),
            },
          },
          ...(paidAtGte
            ? [{ paidAt: null, updatedAt: { gte: paidAtGte } }]
            : [{ paidAt: null }]),
        ],
      },
      include: {
        patient: { select: { fullName: true, avatarUrl: true } },
      },
      orderBy: [{ paidAt: "desc" }, { updatedAt: "desc" }],
    });

    const breakdown = payments.map((p) => ({
      date: p.paidAt ?? p.updatedAt,
      amount: Number(p.amount),
      patientName: p.patient.fullName,
      patientAvatarUrl: p.patient.avatarUrl,
    }));

    return {
      totalEarnings: payments.reduce((sum, p) => sum + Number(p.amount), 0),
      appointmentCount: payments.length,
      breakdown,
    };
  },
};
