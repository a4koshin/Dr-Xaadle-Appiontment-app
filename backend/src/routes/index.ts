import { Router } from "express";
import authRoutes from "./userRoutes";
import doctorRoutes from "./doctorRoutes";
import appointmentRoutes from "./appointmentRoutes";
import paymentRoutes from "./paymentRoutes";
import prescriptionRoutes from "./prescriptionRoutes";
import callRoutes from "./callRoutes";
import chatRoutes from "./chatRoutes";
import homeRoutes from "./homeRoutes";
import notificationRoutes from "./notificationRoutes";
import reviewRoutes from "./reviewRoutes";
import uploadRoutes from "./uploadRoutes";
import patientRoutes from "./patientRoutes";
import waitlistRoutes from "./waitlistRoutes";
import healthProfileRoutes from "./healthProfileRoutes";
import prescriptionRenewalRoutes from "./prescriptionRenewalRoutes";
import notificationPreferencesRoutes from "./notificationPreferencesRoutes";

const router = Router();

router.use("/auth", authRoutes);
router.use("/doctor", doctorRoutes);
router.use("/appointments", appointmentRoutes);
router.use("/payments", paymentRoutes);
router.use("/prescriptions", prescriptionRoutes);
router.use("/calls", callRoutes);
router.use("/chat", chatRoutes);
router.use("/home", homeRoutes);
router.use("/notifications", notificationRoutes);
router.use("/reviews", reviewRoutes);
router.use("/upload", uploadRoutes);
router.use("/patients", patientRoutes);
router.use("/waitlist", waitlistRoutes);
router.use("/health-profile", healthProfileRoutes);
router.use("/prescription-renewals", prescriptionRenewalRoutes);
router.use("/notification-preferences", notificationPreferencesRoutes);

export default router;
