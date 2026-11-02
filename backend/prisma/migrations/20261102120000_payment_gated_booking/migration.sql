-- Add appointment reservation statuses (PostgreSQL: new enum values
-- cannot be used in the same transaction; data backfill is optional).
ALTER TYPE "AppointmentStatus" ADD VALUE IF NOT EXISTS 'PENDING_PAYMENT';
ALTER TYPE "AppointmentStatus" ADD VALUE IF NOT EXISTS 'EXPIRED';

ALTER TYPE "PaymentStatus" ADD VALUE IF NOT EXISTS 'CANCELLED';
ALTER TYPE "PaymentStatus" ADD VALUE IF NOT EXISTS 'EXPIRED';

ALTER TABLE "appointments" ADD COLUMN IF NOT EXISTS "reservationExpiresAt" TIMESTAMP(3);

ALTER TABLE "appointments" ALTER COLUMN "status" SET DEFAULT 'PENDING_PAYMENT';
