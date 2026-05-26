import { Router } from "express";
import { reviewController } from "../controllers/reviewController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { doctorOnly } from "../middlewares/roleMiddleware";
import { validate } from "../middlewares/validateMiddleware";
import { CreateReviewSchema } from "../services/reviewService";

const router = Router();

router.get("/", reviewController.getAll);
router.post(
  "/",
  authMiddleware,
  doctorOnly("PATIENT"),
  validate(CreateReviewSchema),
  reviewController.create,
);

export default router;
