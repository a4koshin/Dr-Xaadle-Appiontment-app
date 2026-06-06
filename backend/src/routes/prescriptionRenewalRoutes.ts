import { Router } from 'express';
import { prescriptionRenewalController } from '../controllers/prescriptionRenewalController';
import { authMiddleware } from '../middlewares/authMiddleware';
import { doctorOnly } from '../middlewares/roleMiddleware';
import { validate } from '../middlewares/validateMiddleware';
import {
  CreateRenewalSchema,
  RespondRenewalSchema,
} from '../services/prescriptionRenewalService';

const router = Router();

router.post(
  '/',
  authMiddleware,
  doctorOnly('PATIENT'),
  validate(CreateRenewalSchema),
  prescriptionRenewalController.create,
);
router.get(
  '/my',
  authMiddleware,
  doctorOnly('PATIENT'),
  prescriptionRenewalController.getMine,
);
router.get(
  '/pending',
  authMiddleware,
  doctorOnly('DOCTOR'),
  prescriptionRenewalController.getPending,
);
router.patch(
  '/:id/approve',
  authMiddleware,
  doctorOnly('DOCTOR'),
  validate(RespondRenewalSchema),
  prescriptionRenewalController.approve,
);
router.patch(
  '/:id/decline',
  authMiddleware,
  doctorOnly('DOCTOR'),
  validate(RespondRenewalSchema),
  prescriptionRenewalController.decline,
);

export default router;
