import { Router } from "express";
import { reviewController } from "../controllers/reviewController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { doctorOnly } from "../middlewares/roleMiddleware";
import { validate } from "../middlewares/validateMiddleware";
import { CreateReviewSchema, ReportReviewSchema } from "../services/reviewService";

const router = Router();

router.get(
  "/reported",
  authMiddleware,
  doctorOnly("DOCTOR"),
  reviewController.getReported,
);
router.get("/", reviewController.getAll);
router.post(
  "/",
  authMiddleware,
  doctorOnly("PATIENT"),
  validate(CreateReviewSchema),
  reviewController.create,
);
router.post(
  "/:reviewId/report",
  authMiddleware,
  doctorOnly("PATIENT", "DOCTOR"),
  validate(ReportReviewSchema),
  reviewController.report,
);

export default router;
