import prisma from '../config/prisma';

export const patientService = {
  listForDoctor: async () => {
    const patients = await prisma.user.findMany({
      where: {
        role: 'PATIENT',
        appointments: { some: {} },
      },
      select: {
        id: true,
        fullName: true,
        phone: true,
        avatarUrl: true,
        healthProfile: { select: { age: true } },
        appointments: {
          orderBy: { scheduledAt: 'desc' },
          take: 1,
          select: {
            id: true,
            scheduledAt: true,
            status: true,
          },
        },
        _count: { select: { appointments: true } },
      },
    });

    return patients
      .map((patient) => ({
        id: patient.id,
        fullName: patient.fullName,
        phone: patient.phone,
        avatarUrl: patient.avatarUrl,
        age: patient.healthProfile?.age ?? null,
        visitCount: patient._count.appointments,
        latestAppointment: patient.appointments[0] ?? null,
      }))
      .sort((a, b) => {
        const aTime = a.latestAppointment?.scheduledAt?.getTime() ?? 0;
        const bTime = b.latestAppointment?.scheduledAt?.getTime() ?? 0;
        return bTime - aTime;
      });
  },

  getPatientHistory: async (patientId: string) => {
    const patient = await prisma.user.findUnique({
      where: { id: patientId, role: 'PATIENT' },
      select: { id: true },
    });

    if (!patient) {
      throw new Error('Patient not found.');
    }

    return prisma.appointment.findMany({
      where: { patientId },
      include: {
        prescription: { include: { medications: true } },
        payment: { select: { id: true, status: true, amount: true, method: true } },
      },
      orderBy: { scheduledAt: 'desc' },
    });
  },
};
