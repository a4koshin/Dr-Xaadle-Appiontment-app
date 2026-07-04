import { Router } from 'express';
import { notificationPreferencesController } from '../controllers/notificationPreferencesController';
import { authMiddleware } from '../middlewares/authMiddleware';
import { doctorOnly } from '../middlewares/roleMiddleware';
import { validate } from '../middlewares/validateMiddleware';
import { NotificationPreferencesSchema } from '../services/notificationPreferencesService';

const router = Router();

router.get(
  '/me',
  authMiddleware,
  doctorOnly('PATIENT'),
  notificationPreferencesController.getMine,
);
router.patch(
  '/me',
  authMiddleware,
  doctorOnly('PATIENT'),
  validate(NotificationPreferencesSchema),
  notificationPreferencesController.updateMine,
);

export default router;
