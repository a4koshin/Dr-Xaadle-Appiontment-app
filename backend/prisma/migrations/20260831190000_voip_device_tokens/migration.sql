-- PushKit VoIP tokens are stored separately from FCM/APNs alert tokens.
CREATE TABLE "voip_device_tokens" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "token" TEXT NOT NULL,
    "deviceId" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "lastUsedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "voip_device_tokens_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "voip_device_tokens_token_key" ON "voip_device_tokens"("token");
CREATE UNIQUE INDEX "voip_device_tokens_userId_deviceId_key" ON "voip_device_tokens"("userId", "deviceId");
CREATE INDEX "voip_device_tokens_userId_idx" ON "voip_device_tokens"("userId");

ALTER TABLE "voip_device_tokens"
ADD CONSTRAINT "voip_device_tokens_userId_fkey"
FOREIGN KEY ("userId") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
