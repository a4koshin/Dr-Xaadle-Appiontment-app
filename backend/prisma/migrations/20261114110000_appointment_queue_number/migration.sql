-- AlterTable
ALTER TABLE "appointments" ADD COLUMN IF NOT EXISTS "queueNumber" INTEGER;

-- CreateIndex
CREATE INDEX IF NOT EXISTS "appointments_scheduledAt_queueNumber_idx" ON "appointments"("scheduledAt", "queueNumber");
