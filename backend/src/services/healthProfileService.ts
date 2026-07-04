import { z } from 'zod';
import prisma from '../config/prisma';

export const HealthProfileSchema = z.object({
  age: z.number().int().min(1).max(120).optional().nullable(),
  gender: z.string().max(20).optional().nullable(),
  bloodType: z.string().max(10).optional().nullable(),
  weight: z.string().max(20).optional().nullable(),
  height: z.string().max(20).optional().nullable(),
  allergies: z.string().max(2000).optional().nullable(),
  chronicConditions: z.string().max(2000).optional().nullable(),
});

export type HealthProfileInput = z.infer<typeof HealthProfileSchema>;

export const healthProfileService = {
  getMyProfile: async (userId: string) => {
    return prisma.patientHealthProfile.findUnique({
      where: { userId },
    });
  },

  getPatientProfile: async (patientId: string) => {
    const user = await prisma.user.findUnique({
      where: { id: patientId, role: 'PATIENT' },
      select: { id: true },
    });
    if (!user) throw new Error('Patient not found.');

    return prisma.patientHealthProfile.findUnique({
      where: { userId: patientId },
    });
  },

  upsertMyProfile: async (userId: string, data: HealthProfileInput) => {
    return prisma.patientHealthProfile.upsert({
      where: { userId },
      create: {
        userId,
        age: data.age ?? null,
        gender: data.gender ?? null,
        bloodType: data.bloodType ?? null,
        weight: data.weight ?? null,
        height: data.height ?? null,
        allergies: data.allergies ?? null,
        chronicConditions: data.chronicConditions ?? null,
      },
      update: {
        age: data.age ?? null,
        gender: data.gender ?? null,
        bloodType: data.bloodType ?? null,
        weight: data.weight ?? null,
        height: data.height ?? null,
        allergies: data.allergies ?? null,
        chronicConditions: data.chronicConditions ?? null,
      },
    });
  },
};
