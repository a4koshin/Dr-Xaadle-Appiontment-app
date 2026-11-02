import { z } from "zod";
import prisma from "../config/prisma";
import { DayOfWeek } from "../generated/prisma/enums";
import { getIO } from "../config/socket";

export const UpdateProfileSchema = z.object({
  bio: z.string().max(1000).optional(),
  specialization: z.string().min(2).max(100).optional(),
  experienceYears: z.number().int().min(0).optional(),
  consultationFee: z.number().min(0).optional(),
  avatarUrl: z.string().url().optional(),
});

export const UpdateAcceptingStatusSchema = z.object({
  isAcceptingConsultations: z.boolean(),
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
export type UpdateAcceptingStatusInput = z.infer<
  typeof UpdateAcceptingStatusSchema
>;

const parseLocalDate = (dateStr: string) => {
  const parts = dateStr.split("-").map(Number);
  if (parts.length !== 3 || parts.some(isNaN)) {
    throw new Error("Invalid date format. Use YYYY-MM-DD.");
  }
  return { parts, date: new Date(parts[0], parts[1] - 1, parts[2]) };
};

const formatLocalSlotDateTime = (dateStr: string, value: Date) => {
  const hh = String(value.getHours()).padStart(2, "0");
  const mm = String(value.getMinutes()).padStart(2, "0");
  return `${dateStr}T${hh}:${mm}:00`;
};

const slotKeyFromInstant = (dateStr: string, value: Date) =>
  formatLocalSlotDateTime(dateStr, value);

export const doctorService = {
  getProfile: async () => {
    const doctorUser = await prisma.user.findFirst({
      where: { role: "DOCTOR" },
      select: { id: true },
    });

    if (!doctorUser) throw new Error("Doctor profile not found.");

    await prisma.doctorProfile.upsert({
      where: { userId: doctorUser.id },
      create: { userId: doctorUser.id, specialization: "General Practice" },
      update: {},
    });

    const doctor = await prisma.user.findUnique({
      where: { id: doctorUser.id },
      select: {
        id: true,
        fullName: true,
        phone: true,
        email: true,
        role: true,
        avatarUrl: true,
        createdAt: true,
        doctorProfile: {
          include: {
            availability: { where: { isActive: true } },
            services: { orderBy: { createdAt: "asc" } },
          },
        },
      },
    });

    const userAvatar = doctor?.avatarUrl ?? null;
    const doctorAvatar = doctor?.doctorProfile?.avatarUrl ?? null;
    return {
      ...doctor!,
      avatarUrl: userAvatar ?? doctorAvatar,
      doctorProfile: doctor?.doctorProfile
        ? {
            ...doctor.doctorProfile,
            avatarUrl: doctorAvatar ?? userAvatar,
          }
        : doctor?.doctorProfile ?? null,
    };
  },

  getAvailableSlots: async (dateStr: string) => {
    const { parts, date } = parseLocalDate(dateStr);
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

    const dayStart = new Date(parts[0], parts[1] - 1, parts[2], 0, 0, 0, 0);
    const dayEnd = new Date(parts[0], parts[1] - 1, parts[2], 23, 59, 59, 999);

    const booked = await prisma.appointment.findMany({
      where: {
        scheduledAt: { gte: dayStart, lte: dayEnd },
        OR: [
          { status: "APPROVED" },
          { status: "PENDING", payment: { status: "SUCCESS" } },
          {
            status: "PENDING_PAYMENT",
            reservationExpiresAt: { gt: new Date() },
          },
        ],
      },
      select: { scheduledAt: true },
    });

    const bookedTimes = new Set(
      booked.map((appointment) =>
        slotKeyFromInstant(dateStr, new Date(appointment.scheduledAt)),
      ),
    );

    const slots: { time: string; available: boolean }[] = [];

    for (const avail of doctorProfile.availability) {
      const [startH, startM] = avail.startTime.split(":").map(Number);
      const [endH, endM] = avail.endTime.split(":").map(Number);

      const current = new Date(date);
      current.setHours(startH, startM, 0, 0);

      const end = new Date(date);
      end.setHours(endH, endM, 0, 0);

      while (current < end) {
        const slotTime = formatLocalSlotDateTime(dateStr, current);
        slots.push({
          time: slotTime,
          available: !bookedTimes.has(slotTime),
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

    const activeSlots = input.slots.filter((slot) => slot.isActive);

    const result = await prisma.$transaction(async (tx) => {
      // Turn off every day first so toggled-off days stop showing to patients.
      await tx.availability.updateMany({
        where: { doctorId: profile.id },
        data: { isActive: false },
      });

      if (activeSlots.length === 0) return [];

      return Promise.all(
        activeSlots.map((slot) =>
          tx.availability.upsert({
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
              isActive: true,
            },
            create: { doctorId: profile.id, ...slot, isActive: true },
          }),
        ),
      );
    });

    try {
      getIO().emit("availability:updated", {
        activeDays: activeSlots.map((s) => s.dayOfWeek),
      });
    } catch (_) {}

    return result;
  },

  updateProfile: async (doctorUserId: string, input: UpdateProfileInput) => {
    const profile = await prisma.doctorProfile.upsert({
      where: { userId: doctorUserId },
      create: {
        userId: doctorUserId,
        specialization: input.specialization ?? "General Practice",
        bio: input.bio,
        experienceYears: input.experienceYears ?? 0,
        consultationFee: input.consultationFee ?? 5.0,
        avatarUrl: input.avatarUrl,
      },
      update: input,
    });

    if (input.avatarUrl) {
      await prisma.user.update({
        where: { id: doctorUserId },
        data: { avatarUrl: input.avatarUrl },
      });
    }

    return profile;
  },

  updateAcceptingStatus: async (
    doctorUserId: string,
    input: UpdateAcceptingStatusInput,
  ) => {
    return prisma.doctorProfile.upsert({
      where: { userId: doctorUserId },
      create: {
        userId: doctorUserId,
        specialization: "General Practice",
        isAcceptingConsultations: input.isAcceptingConsultations,
      },
      update: {
        isAcceptingConsultations: input.isAcceptingConsultations,
      },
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
