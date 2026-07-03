import { Router } from "express";
import { appointmentController } from "../controllers/appointmentController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { doctorOnly } from "../middlewares/roleMiddleware";
import { validate } from "../middlewares/validateMiddleware";
import { CreateAppointmentSchema, RescheduleAppointmentSchema, CancelAppointmentSchema } from "../services/appointmentService";

const router = Router();

router.post("/", authMiddleware, doctorOnly("PATIENT"), validate(CreateAppointmentSchema), appointmentController.create);
router.get("/my", authMiddleware, doctorOnly("PATIENT"), appointmentController.getMy);
router.get("/pending", authMiddleware, doctorOnly("DOCTOR"), appointmentController.getPending);
router.get("/all", authMiddleware, doctorOnly("DOCTOR"), appointmentController.getAll);
router.get("/:id", authMiddleware, appointmentController.getById);
router.patch("/:id/approve", authMiddleware, doctorOnly("DOCTOR"), appointmentController.approve);
router.patch("/:id/decline", authMiddleware, doctorOnly("DOCTOR", "ADMIN"), appointmentController.decline);
router.patch("/:id/cancel", authMiddleware, doctorOnly("PATIENT"), validate(CancelAppointmentSchema), appointmentController.cancel);
router.patch("/:id/complete", authMiddleware, doctorOnly("DOCTOR"), appointmentController.complete);
router.patch("/:id/reschedule", authMiddleware, doctorOnly("PATIENT"), validate(RescheduleAppointmentSchema), appointmentController.reschedule);

export default router;
