import { Router } from "express";
import { doctorReportController } from "../controllers/doctorReportController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { doctorOnly } from "../middlewares/roleMiddleware";
import { validateQuery } from "../middlewares/validateMiddleware";
import {
  DoctorReportsQuerySchema,
  DoctorReportAnalyticsQuerySchema,
  DoctorReportYearlyQuerySchema,
  DoctorReportExportQuerySchema,
} from "../services/doctorReportService";

const router = Router();

router.get(
  "/reports",
  authMiddleware,
  doctorOnly("DOCTOR"),
  validateQuery(DoctorReportsQuerySchema),
  doctorReportController.getReports,
);

router.get(
  "/reports/analytics",
  authMiddleware,
  doctorOnly("DOCTOR"),
  validateQuery(DoctorReportAnalyticsQuerySchema),
  doctorReportController.getAnalytics,
);

router.get(
  "/reports/comparison",
  authMiddleware,
  doctorOnly("DOCTOR"),
  validateQuery(DoctorReportsQuerySchema),
  doctorReportController.getComparison,
);

router.get(
  "/reports/yearly",
  authMiddleware,
  doctorOnly("DOCTOR"),
  validateQuery(DoctorReportYearlyQuerySchema),
  doctorReportController.getYearlyBreakdown,
);

router.get(
  "/reports/export",
  authMiddleware,
  doctorOnly("DOCTOR"),
  validateQuery(DoctorReportExportQuerySchema),
  doctorReportController.exportReport,
);

export default router;
