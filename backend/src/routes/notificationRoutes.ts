import { Router } from "express";
import { notificationController } from "../controllers/notificationController";
import { authMiddleware } from "../middlewares/authMiddleware";

const router = Router();

router.get("/", authMiddleware, notificationController.getNotifications);
router.patch("/read-all", authMiddleware, notificationController.markAllRead);

export default router;
