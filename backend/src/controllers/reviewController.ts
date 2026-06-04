import { Request, Response } from "express";
import { reviewService } from "../services/reviewService";

export const reviewController = {
  create: async (req: Request, res: Response) => {
    try {
      const result = await reviewService.createReview(req.user!.id, req.body);

      return res.status(201).json({
        success: true,
        message: "Review submitted.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getAll: async (_req: Request, res: Response) => {
    try {
      const result = await reviewService.getReviews();

      return res.status(200).json({
        success: true,
        message: "Reviews retrieved.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  report: async (req: Request, res: Response) => {
    try {
      const result = await reviewService.reportReview(
        req.params.reviewId as string,
        req.user!.id,
        req.body.reason,
      );

      return res.status(201).json({
        success: true,
        message: "Review reported.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },

  getReported: async (_req: Request, res: Response) => {
    try {
      const result = await reviewService.getReportedReviews();

      return res.status(200).json({
        success: true,
        message: "Reported reviews retrieved.",
        data: result,
      });
    } catch (error: any) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }
  },
};
