import { Router } from 'express';
import { waitlistController } from '../controllers/waitlistController';
import { authMiddleware } from '../middlewares/authMiddleware';
import { doctorOnly } from '../middlewares/roleMiddleware';
import { validate } from '../middlewares/validateMiddleware';
import { JoinWaitlistSchema } from '../services/waitlistService';

const router = Router();

router.post(
  '/',
  authMiddleware,
  doctorOnly('PATIENT'),
  validate(JoinWaitlistSchema),
  waitlistController.join,
);
router.delete(
  '/:date',
  authMiddleware,
  doctorOnly('PATIENT'),
  waitlistController.leave,
);
router.get(
  '/status',
  authMiddleware,
  doctorOnly('PATIENT'),
  waitlistController.status,
);
router.get(
  '/my',
  authMiddleware,
  doctorOnly('PATIENT'),
  waitlistController.getMy,
);

export default router;
