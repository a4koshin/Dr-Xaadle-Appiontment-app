-- AlterTable
ALTER TABLE "payments" ADD COLUMN IF NOT EXISTS "currency" TEXT NOT NULL DEFAULT 'USD';
ALTER TABLE "payments" ADD COLUMN IF NOT EXISTS "issuerTransactionId" TEXT;
ALTER TABLE "payments" ADD COLUMN IF NOT EXISTS "providerRequestId" TEXT;
ALTER TABLE "payments" ADD COLUMN IF NOT EXISTS "providerState" TEXT;
ALTER TABLE "payments" ADD COLUMN IF NOT EXISTS "providerPurchaseSentAt" TIMESTAMP(3);

-- CreateTable
CREATE TABLE IF NOT EXISTS "processed_webhook_events" (
    "id" TEXT NOT NULL,
    "eventId" TEXT NOT NULL,
    "eventType" TEXT,
    "reference" TEXT,
    "processedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "processed_webhook_events_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX IF NOT EXISTS "processed_webhook_events_eventId_key" ON "processed_webhook_events"("eventId");
