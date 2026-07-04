-- CreateTable
CREATE TABLE "notification_preferences" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "appointmentRemindersSms" BOOLEAN NOT NULL DEFAULT false,
    "appointmentRemindersPush" BOOLEAN NOT NULL DEFAULT true,
    "appointmentRemindersEmail" BOOLEAN NOT NULL DEFAULT true,
    "prescriptionUpdatesSms" BOOLEAN NOT NULL DEFAULT false,
    "prescriptionUpdatesPush" BOOLEAN NOT NULL DEFAULT true,
    "prescriptionUpdatesEmail" BOOLEAN NOT NULL DEFAULT true,
    "marketingMessagesSms" BOOLEAN NOT NULL DEFAULT false,
    "marketingMessagesPush" BOOLEAN NOT NULL DEFAULT false,
    "marketingMessagesEmail" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "notification_preferences_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "notification_preferences_userId_key" ON "notification_preferences"("userId");

-- AddForeignKey
ALTER TABLE "notification_preferences" ADD CONSTRAINT "notification_preferences_userId_fkey" FOREIGN KEY ("userId") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
