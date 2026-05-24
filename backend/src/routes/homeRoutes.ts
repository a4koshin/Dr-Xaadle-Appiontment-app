import { Router } from "express";
import { homeController } from "../controllers/homeController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { doctorOnly } from "../middlewares/roleMiddleware";

const router = Router();

router.get(
  "/patient",
  authMiddleware,
  doctorOnly("PATIENT"),
  homeController.patientHome,
);
router.get(
  "/doctor",
  authMiddleware,
  doctorOnly("DOCTOR"),
  homeController.doctorHome,
);

export default router;
