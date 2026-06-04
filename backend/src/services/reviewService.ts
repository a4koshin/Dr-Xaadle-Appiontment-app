import { z } from "zod";
import prisma from "../config/prisma";

export const CreateReviewSchema = z.object({
  appointmentId: z.string().min(1),
  rating: z.number().int().min(1).max(5),
  comment: z.string().max(1000).optional(),
});

export const ReportReviewSchema = z.object({
  reason: z.string().min(3).max(500),
});

export type CreateReviewInput = z.infer<typeof CreateReviewSchema>;

export const reviewService = {
  createReview: async (patientId: string, data: CreateReviewInput) => {
    const appt = await prisma.appointment.findUnique({
      where: { id: data.appointmentId },
    });

    if (!appt) throw new Error("Appointment not found.");
    if (appt.patientId !== patientId) throw new Error("Access denied.");
    if (appt.status !== "COMPLETED") {
      throw new Error("Can only review completed appointments.");
    }

    const existing = await prisma.review.findUnique({
      where: { appointmentId: data.appointmentId },
    });
    if (existing) throw new Error("You have already reviewed this appointment.");

    const doctorProfile = await prisma.doctorProfile.findFirst();
    if (!doctorProfile) throw new Error("Doctor profile not found.");

    const review = await prisma.review.create({
      data: {
        patientId,
        doctorProfileId: doctorProfile.id,
        appointmentId: data.appointmentId,
        rating: data.rating,
        comment: data.comment,
      },
    });

    // Recalculate doctor rating
    const allReviews = await prisma.review.findMany({
      where: { doctorProfileId: doctorProfile.id },
      select: { rating: true },
    });
    const avgRating =
      allReviews.reduce((sum: number, r: { rating: number }) => sum + r.rating, 0) / allReviews.length;

    await prisma.doctorProfile.update({
      where: { id: doctorProfile.id },
      data: { rating: Math.round(avgRating * 10) / 10 },
    });

    return review;
  },

  getReviews: async () => {
    return prisma.review.findMany({
      include: {
        patient: { select: { id: true, fullName: true } },
      },
      orderBy: { createdAt: "desc" },
    });
  },

  reportReview: async (
    reviewId: string,
    reportedBy: string,
    reason: string,
  ) => {
    const review = await prisma.review.findUnique({ where: { id: reviewId } });
    if (!review) throw new Error("Review not found.");

    const existing = await prisma.report.findFirst({
      where: { reviewId, reportedBy },
    });
    if (existing) throw new Error("You have already reported this review.");

    return prisma.report.create({
      data: { reviewId, reportedBy, reason },
    });
  },

  getReportedReviews: async () => {
    const reports = await prisma.report.findMany({
      include: {
        review: {
          include: {
            patient: { select: { id: true, fullName: true } },
          },
        },
        reporter: { select: { id: true, fullName: true } },
      },
      orderBy: { createdAt: "desc" },
    });

    return reports.map((r) => ({
      reportId: r.id,
      reason: r.reason,
      reportedAt: r.createdAt,
      reportedBy: r.reporter,
      review: r.review,
    }));
  },
};
