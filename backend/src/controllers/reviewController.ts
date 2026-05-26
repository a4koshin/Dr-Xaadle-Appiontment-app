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
};
