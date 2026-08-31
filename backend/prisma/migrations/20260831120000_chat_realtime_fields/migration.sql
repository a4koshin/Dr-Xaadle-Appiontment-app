-- AlterTable
ALTER TABLE "chat_messages" ADD COLUMN "conversationId" TEXT;
ALTER TABLE "chat_messages" ADD COLUMN "receiverId" TEXT;
ALTER TABLE "chat_messages" ADD COLUMN "messageType" TEXT NOT NULL DEFAULT 'text';
ALTER TABLE "chat_messages" ADD COLUMN "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE "chat_messages" ADD COLUMN "isRead" BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE "chat_messages" ADD COLUMN "readAt" TIMESTAMP(3);
ALTER TABLE "chat_messages" ADD COLUMN "deliveredAt" TIMESTAMP(3);
ALTER TABLE "chat_messages" ADD COLUMN "clientMessageId" TEXT;

-- Backfill conversation + receiver from the parent appointment.
UPDATE "chat_messages" AS cm
SET
  "conversationId" = a."patientId",
  "receiverId" = CASE
    WHEN cm."senderId" = a."patientId" THEN (
      SELECT u.id FROM "users" u WHERE u.role = 'DOCTOR' LIMIT 1
    )
    ELSE a."patientId"
  END
FROM "appointments" a
WHERE cm."appointmentId" = a.id;

DELETE FROM "chat_messages"
WHERE "appointmentId" NOT IN (SELECT id FROM "appointments");

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM "chat_messages"
    WHERE "conversationId" IS NULL OR "receiverId" IS NULL
  ) THEN
    RAISE EXCEPTION 'chat_messages backfill failed: missing conversationId or receiverId (is a DOCTOR user present?)';
  END IF;
END $$;

ALTER TABLE "chat_messages" ALTER COLUMN "conversationId" SET NOT NULL;
ALTER TABLE "chat_messages" ALTER COLUMN "receiverId" SET NOT NULL;

-- CreateIndex
CREATE UNIQUE INDEX "chat_messages_senderId_clientMessageId_key" ON "chat_messages"("senderId", "clientMessageId");
CREATE INDEX "chat_messages_conversationId_createdAt_idx" ON "chat_messages"("conversationId", "createdAt");
CREATE INDEX "chat_messages_receiverId_isRead_idx" ON "chat_messages"("receiverId", "isRead");

-- AddForeignKey
ALTER TABLE "chat_messages" ADD CONSTRAINT "chat_messages_receiverId_fkey" FOREIGN KEY ("receiverId") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
