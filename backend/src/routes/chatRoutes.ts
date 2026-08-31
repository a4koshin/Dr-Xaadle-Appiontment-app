import { Router } from "express";
import { chatController } from "../controllers/chatController";
import { authMiddleware } from "../middlewares/authMiddleware";

const router = Router();

router.get(
  "/conversations",
  authMiddleware,
  chatController.listConversations,
);
router.get(
  "/:appointmentId/messages",
  authMiddleware,
  chatController.getMessages,
);
router.post(
  "/:appointmentId/messages",
  authMiddleware,
  chatController.createMessage,
);
router.patch(
  "/:appointmentId/read",
  authMiddleware,
  chatController.markRead,
);

export default router;
