import { Router } from "express";
import { doctorController } from "../controllers/doctorController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { doctorOnly } from "../middlewares/roleMiddleware";
import { validate, validateQuery } from "../middlewares/validateMiddleware";
import {
  AvailabilitySchema,
  UpdateProfileSchema,
  UpdateAcceptingStatusSchema,
  CreateServiceSchema,
  UpdateServiceSchema,
} from "../services/doctorService";
import { z } from "zod";

const DateQuerySchema = z.object({
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, "Date must be YYYY-MM-DD"),
});

const router = Router();

router.get("/profile", authMiddleware, doctorController.getProfile);
router.get("/slots", authMiddleware, validateQuery(DateQuerySchema), doctorController.getSlots);
router.put(
  "/availability",
  authMiddleware,
  doctorOnly("DOCTOR"),
  validate(AvailabilitySchema),
  doctorController.updateAvailability,
);
router.patch(
  "/profile",
  authMiddleware,
  doctorOnly("DOCTOR"),
  validate(UpdateProfileSchema),
  doctorController.updateProfile,
);
router.patch(
  "/status",
  authMiddleware,
  doctorOnly("DOCTOR"),
  validate(UpdateAcceptingStatusSchema),
  doctorController.updateAcceptingStatus,
);

// Doctor services
router.get("/services", authMiddleware, doctorController.getServices);
router.post(
  "/services",
  authMiddleware,
  doctorOnly("DOCTOR"),
  validate(CreateServiceSchema),
  doctorController.createService,
);
router.patch(
  "/services/:id",
  authMiddleware,
  doctorOnly("DOCTOR"),
  validate(UpdateServiceSchema),
  doctorController.updateService,
);
router.delete(
  "/services/:id",
  authMiddleware,
  doctorOnly("DOCTOR"),
  doctorController.deleteService,
);

export default router;
