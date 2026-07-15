import "dotenv/config";

import { PrismaPg } from "@prisma/adapter-pg";
import { hashPassword } from "../src/lib/password";
import { PrismaClient } from "../src/generated/prisma/client";
import { DayOfWeek, Role } from "../src/generated/prisma/enums";

const connectionString =
  process.env.DIRECT_URL ?? process.env.DATABASE_URL ?? "";

const prisma = new PrismaClient({
  adapter: new PrismaPg({ connectionString }),
});

const DOCTOR_PHONE = "252619000001";
const DOCTOR_EMAIL = "doctor@drxaadle.com";
const DOCTOR_PASSWORD = "Doctor@123";

const WEEKDAY_SLOTS: Array<{
  dayOfWeek: DayOfWeek;
  startTime: string;
  endTime: string;
}> = [
  { dayOfWeek: DayOfWeek.MONDAY, startTime: "09:00", endTime: "17:00" },
  { dayOfWeek: DayOfWeek.TUESDAY, startTime: "09:00", endTime: "17:00" },
  { dayOfWeek: DayOfWeek.WEDNESDAY, startTime: "09:00", endTime: "17:00" },
  { dayOfWeek: DayOfWeek.THURSDAY, startTime: "09:00", endTime: "17:00" },
  { dayOfWeek: DayOfWeek.FRIDAY, startTime: "09:00", endTime: "17:00" },
];

async function seedDoctor() {
  const hashedPassword = await hashPassword(DOCTOR_PASSWORD);

  const doctor = await prisma.user.upsert({
    where: { phone: DOCTOR_PHONE },
    create: {
      fullName: "Dr. Xaadle",
      phone: DOCTOR_PHONE,
      email: DOCTOR_EMAIL,
      password: hashedPassword,
      role: Role.DOCTOR,
      doctorProfile: {
        create: {
          bio: "Seed doctor account for development and testing.",
          specialization: "General Practice",
          experienceYears: 10,
          consultationFee: 5,
          isAcceptingConsultations: true,
        },
      },
      notificationPreferences: {
        create: {},
      },
    },
    update: {
      fullName: "Dr. Xaadle",
      email: DOCTOR_EMAIL,
      password: hashedPassword,
      role: Role.DOCTOR,
      deletedAt: null,
    },
    include: { doctorProfile: true },
  });

  let profile = doctor.doctorProfile;
  if (!profile) {
    profile = await prisma.doctorProfile.create({
      data: {
        userId: doctor.id,
        specialization: "General Practice",
        experienceYears: 10,
        consultationFee: 5,
        isAcceptingConsultations: true,
        bio: "Seed doctor account for development and testing.",
      },
    });
  }

  for (const slot of WEEKDAY_SLOTS) {
    await prisma.availability.upsert({
      where: {
        doctorId_dayOfWeek_startTime: {
          doctorId: profile.id,
          dayOfWeek: slot.dayOfWeek,
          startTime: slot.startTime,
        },
      },
      create: {
        doctorId: profile.id,
        dayOfWeek: slot.dayOfWeek,
        startTime: slot.startTime,
        endTime: slot.endTime,
        slotMinutes: 30,
        isActive: true,
      },
      update: {
        endTime: slot.endTime,
        slotMinutes: 30,
        isActive: true,
      },
    });
  }

  await prisma.notificationPreferences.upsert({
    where: { userId: doctor.id },
    create: { userId: doctor.id },
    update: {},
  });

  return doctor;
}

async function main() {
  const doctor = await seedDoctor();

  console.log("Doctor seed complete.");
  console.log("  Phone:  +252 619 000 001  (login with OTP 000000 in dev)");
  console.log("  Email: ", DOCTOR_EMAIL);
  console.log("  Role:  ", doctor.role);
  console.log("  User ID:", doctor.id);
}

main()
  .catch((error) => {
    console.error("Seed failed:", error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
