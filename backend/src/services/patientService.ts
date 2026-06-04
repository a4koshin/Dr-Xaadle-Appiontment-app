import prisma from '../config/prisma';

export const patientService = {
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
