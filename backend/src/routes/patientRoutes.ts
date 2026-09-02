import { Router } from 'express';
import { patientController } from '../controllers/patientController';
import { authMiddleware } from '../middlewares/authMiddleware';
import { doctorOnly } from '../middlewares/roleMiddleware';

const router = Router();

router.get(
  '/',
  authMiddleware,
  doctorOnly('DOCTOR'),
  patientController.list,
);

router.get(
  '/:patientId/history',
  authMiddleware,
  doctorOnly('DOCTOR'),
  patientController.getHistory,
);

export default router;
