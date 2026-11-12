import { Router } from "express";
import { paymentController } from "../controllers/paymentController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { doctorOnly } from "../middlewares/roleMiddleware";
import { validate } from "../middlewares/validateMiddleware";
import {
  InitiatePaymentSchema,
  ConfirmPaymentSchema,
} from "../services/paymentService";

const router = Router();

// Public — Waafi HMAC verified inside the controller/service (not JWT).
router.post("/webhook", paymentController.webhook);

router.post(
  "/initiate",
  authMiddleware,
  doctorOnly("PATIENT"),
  validate(InitiatePaymentSchema),
  paymentController.initiate,
);
/** @deprecated Legacy OTP confirm for older app builds. New clients poll status. */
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
  "/:reference/status",
  authMiddleware,
  doctorOnly("PATIENT"),
  paymentController.getStatus,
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
