import { z } from "zod";
import prisma from "../config/prisma";
import { DayOfWeek } from "../generated/prisma/enums";

export const UpdateProfileSchema = z.object({
  bio: z.string().max(1000).optional(),
  specialization: z.string().min(2).max(100).optional(),
  experienceYears: z.number().int().min(0).optional(),
  consultationFee: z.number().min(0).optional(),
  avatarUrl: z.string().url().optional(),
});

export const AvailabilitySchema = z.object({
  slots: z.array(
    z.object({
      dayOfWeek: z.nativeEnum(DayOfWeek),
      startTime: z.string().regex(/^\d{2}:\d{2}$/),
      endTime: z.string().regex(/^\d{2}:\d{2}$/),
      slotMinutes: z.number().int().min(15).max(120).default(30),
      isActive: z.boolean().default(true),
    }),
  ),
});

export const CreateServiceSchema = z.object({
  title: z.string().min(2).max(100),
  description: z.string().max(1000).optional(),
  durationMin: z.number().int().min(5).max(480),
});

export const UpdateServiceSchema = CreateServiceSchema.partial();

export type UpdateProfileInput = z.infer<typeof UpdateProfileSchema>;
export type AvailabilityInput = z.infer<typeof AvailabilitySchema>;
export type CreateServiceInput = z.infer<typeof CreateServiceSchema>;
export type UpdateServiceInput = z.infer<typeof UpdateServiceSchema>;

export const doctorService = {
  getProfile: async () => {
    const doctor = await prisma.user.findFirst({
      where: { role: "DOCTOR" },
      select: {
        id: true,
        fullName: true,
        phone: true,
        email: true,
        doctorProfile: {
          include: {
            availability: { where: { isActive: true } },
            services: { orderBy: { createdAt: "asc" } },
          },
        },
      },
    });

    if (!doctor) throw new Error("Doctor profile not found.");
    return doctor;
  },

  getAvailableSlots: async (dateStr: string) => {
    const date = new Date(dateStr);
    if (isNaN(date.getTime()))
      throw new Error("Invalid date format. Use YYYY-MM-DD.");

    const dayName = date
      .toLocaleDateString("en-US", { weekday: "long" })
      .toUpperCase() as DayOfWeek;

    const doctor = await prisma.user.findFirst({ where: { role: "DOCTOR" } });
    if (!doctor) throw new Error("No doctor found.");

    const doctorProfile = await prisma.doctorProfile.findUnique({
      where: { userId: doctor.id },
      include: {
        availability: {
          where: { dayOfWeek: dayName, isActive: true },
        },
      },
    });

    if (!doctorProfile || doctorProfile.availability.length === 0) {
      return { date: dateStr, day: dayName, slots: [] };
    }

    const dayStart = new Date(dateStr + "T00:00:00.000Z");
    const dayEnd = new Date(dateStr + "T23:59:59.999Z");

    const booked = await prisma.appointment.findMany({
      where: {
        scheduledAt: { gte: dayStart, lte: dayEnd },
        status: { in: ["PENDING", "APPROVED"] },
      },
      select: { scheduledAt: true },
    });

    const bookedTimes = new Set(booked.map((a) => a.scheduledAt.toISOString()));

    const slots: { time: string; available: boolean }[] = [];

    for (const avail of doctorProfile.availability) {
      const [startH, startM] = avail.startTime.split(":").map(Number);
      const [endH, endM] = avail.endTime.split(":").map(Number);

      const base = new Date(dateStr);
      const current = new Date(base);
      current.setHours(startH, startM, 0, 0);

      const end = new Date(base);
      end.setHours(endH, endM, 0, 0);

      while (current < end) {
        slots.push({
          time: current.toISOString(),
          available: !bookedTimes.has(current.toISOString()),
        });
        current.setTime(current.getTime() + avail.slotMinutes * 60 * 1000);
      }
    }

    return { date: dateStr, day: dayName, slots };
  },

  updateAvailability: async (
    doctorUserId: string,
    input: AvailabilityInput,
  ) => {
    const profile = await prisma.doctorProfile.findUnique({
      where: { userId: doctorUserId },
    });
    if (!profile) throw new Error("Doctor profile not found.");

    const upserts = input.slots.map((slot) =>
      prisma.availability.upsert({
        where: {
          doctorId_dayOfWeek_startTime: {
            doctorId: profile.id,
            dayOfWeek: slot.dayOfWeek,
            startTime: slot.startTime,
          },
        },
        update: {
          endTime: slot.endTime,
          slotMinutes: slot.slotMinutes,
          isActive: slot.isActive,
        },
        create: { doctorId: profile.id, ...slot },
      }),
    );

    return prisma.$transaction(upserts);
  },

  updateProfile: async (doctorUserId: string, input: UpdateProfileInput) => {
    const profile = await prisma.doctorProfile.findUnique({
      where: { userId: doctorUserId },
    });
    if (!profile) throw new Error("Doctor profile not found.");

    return prisma.doctorProfile.update({
      where: { id: profile.id },
      data: input,
    });
  },

  getServices: async () => {
    const doctor = await prisma.user.findFirst({ where: { role: "DOCTOR" } });
    if (!doctor) throw new Error("No doctor found.");

    const profile = await prisma.doctorProfile.findUnique({
      where: { userId: doctor.id },
    });
    if (!profile) throw new Error("Doctor profile not found.");

    return prisma.doctorService.findMany({
      where: { doctorId: profile.id },
      orderBy: { createdAt: "asc" },
    });
  },

  createService: async (doctorUserId: string, input: CreateServiceInput) => {
    const profile = await prisma.doctorProfile.findUnique({
      where: { userId: doctorUserId },
    });
    if (!profile) throw new Error("Doctor profile not found.");

    return prisma.doctorService.create({
      data: { doctorId: profile.id, ...input },
    });
  },

  updateService: async (
    doctorUserId: string,
    serviceId: string,
    input: UpdateServiceInput,
  ) => {
    const profile = await prisma.doctorProfile.findUnique({
      where: { userId: doctorUserId },
    });
    if (!profile) throw new Error("Doctor profile not found.");

    const service = await prisma.doctorService.findUnique({
      where: { id: serviceId },
    });
    if (!service || service.doctorId !== profile.id) {
      throw new Error("Service not found.");
    }

    return prisma.doctorService.update({
      where: { id: serviceId },
      data: input,
    });
  },

  deleteService: async (doctorUserId: string, serviceId: string) => {
    const profile = await prisma.doctorProfile.findUnique({
      where: { userId: doctorUserId },
    });
    if (!profile) throw new Error("Doctor profile not found.");

    const service = await prisma.doctorService.findUnique({
      where: { id: serviceId },
    });
    if (!service || service.doctorId !== profile.id) {
      throw new Error("Service not found.");
    }

    return prisma.doctorService.delete({ where: { id: serviceId } });
  },
};
