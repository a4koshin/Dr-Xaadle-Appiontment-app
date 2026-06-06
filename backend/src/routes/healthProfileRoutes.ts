import { Router } from 'express';
import { healthProfileController } from '../controllers/healthProfileController';
import { authMiddleware } from '../middlewares/authMiddleware';
import { doctorOnly } from '../middlewares/roleMiddleware';
import { validate } from '../middlewares/validateMiddleware';
import { HealthProfileSchema } from '../services/healthProfileService';

const router = Router();

router.get(
  '/me',
  authMiddleware,
  doctorOnly('PATIENT'),
  healthProfileController.getMine,
);
router.patch(
  '/me',
  authMiddleware,
  doctorOnly('PATIENT'),
  validate(HealthProfileSchema),
  healthProfileController.upsertMine,
);
router.get(
  '/:patientId',
  authMiddleware,
  doctorOnly('DOCTOR'),
  healthProfileController.getPatient,
);

export default router;
