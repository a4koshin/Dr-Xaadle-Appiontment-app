import { Router } from "express";
import { prescriptionController } from "../controllers/prescriptionController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { doctorOnly } from "../middlewares/roleMiddleware";

const router = Router();

router.post(
  "/:appointmentId",
  authMiddleware,
  doctorOnly("DOCTOR"),
  prescriptionController.create,
);
router.get("/:appointmentId/pdf", authMiddleware, prescriptionController.getPdf);
router.get("/:appointmentId", authMiddleware, prescriptionController.get);

export default router;
