import { Router } from "express";
import { callController } from "../controllers/callController";
import { authMiddleware } from "../middlewares/authMiddleware";

const router = Router();

router.get("/token/:appointmentId", authMiddleware, callController.getToken);
router.post("/end/:appointmentId", authMiddleware, callController.endCall);

export default router;
