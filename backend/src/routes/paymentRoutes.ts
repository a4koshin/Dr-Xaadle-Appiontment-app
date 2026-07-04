import { Router } from "express";
import { paymentController } from "../controllers/paymentController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { doctorOnly } from "../middlewares/roleMiddleware";
import { validate } from "../middlewares/validateMiddleware";
import {
  InitiatePaymentSchema,
  ConfirmPaymentSchema,
  WebhookSchema,
} from "../services/paymentService";

const router = Router();

// Public — called by Hormuud/Somtel gateway, no auth
router.post("/webhook", validate(WebhookSchema), paymentController.webhook);

router.post(
  "/initiate",
  authMiddleware,
  doctorOnly("PATIENT"),
  validate(InitiatePaymentSchema),
  paymentController.initiate,
);
router.post(
  "/confirm",
  authMiddleware,
  doctorOnly("PATIENT"),
  validate(ConfirmPaymentSchema),
  paymentController.confirm,
);
router.get(
  "/my",
  authMiddleware,
  doctorOnly("PATIENT"),
  paymentController.getMyPayments,
);
router.get(
  "/:appointmentId/receipt",
  authMiddleware,
  doctorOnly("PATIENT"),
  paymentController.getReceipt,
);
router.get(
  "/:appointmentId/receipt/pdf",
  authMiddleware,
  doctorOnly("PATIENT"),
  paymentController.getReceiptPdf,
);
router.post(
  "/:appointmentId/refund",
  authMiddleware,
  doctorOnly("DOCTOR"),
  paymentController.refund,
);

export default router;
