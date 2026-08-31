# Real-time chat (Socket.IO)

Chat uses the existing `/chat` namespace. Messages are still stored against an appointment, and the logical conversation id is the **patient id** (one thread per patient).

## Authentication

The socket handshake must include the access JWT. The server **never** trusts `senderId` from the client.

```text
handshake.auth.token = <access JWT>
```

`Authorization: Bearer <token>` is also accepted. On connect the socket joins `user:{userId}`.

## Rooms

| Room | When |
|------|--------|
| `user:{userId}` | Automatically on authenticated connect |
| `conversation:{patientId}` | After `join-chat` when access is verified |

Legacy `patient:{patientId}` helper remains on the service but new events use `conversation:{id}`.

## Client → server events

### `join-chat`

```json
{ "appointmentId": "..." }
```

Verifies the user can access that appointment, joins `conversation:{patientId}`, and marks inbound messages read.

### `leave-chat`

```json
{ "appointmentId": "..." }
```

### `send-message`

```json
{
  "appointmentId": "...",
  "message": "Hello",
  "clientMessageId": "unique-per-sender",
  "messageType": "text"
}
```

`senderId` is taken from the JWT. Duplicate `clientMessageId` values for the same sender are idempotent (the original row is returned).

### `mark-read`

```json
{ "appointmentId": "..." }
```

## Server → client events

### `message-ack`

Sent only to the sending socket.

```json
{
  "ok": true,
  "clientMessageId": "...",
  "message": { "...serialized message..." }
}
```

On failure:

```json
{
  "ok": false,
  "clientMessageId": "...",
  "appointmentId": "...",
  "message": "Access denied."
}
```

### `new-message`

Emitted once to sockets in `conversation:{patientId}` **or** `user:{receiverId}`, excluding the sender socket.

### `message-delivered`

```json
{
  "messageId": "...",
  "clientMessageId": "...",
  "deliveredAt": "ISO-8601"
}
```

### `message-read`

```json
{
  "appointmentId": "...",
  "conversationId": "...",
  "messageIds": ["..."],
  "readerId": "..."
}
```

### `chat-error`

```json
{ "appointmentId": "...", "clientMessageId": "...", "message": "..." }
```

## REST

| Method | Path | Purpose |
|--------|------|---------|
| `GET` | `/api/chat/conversations` | Inbox list (JWT) |
| `GET` | `/api/chat/:appointmentId/messages?since=` | History / missed-message sync |
| `POST` | `/api/chat/:appointmentId/messages` | Send fallback when the socket is down (same idempotency) |
| `PATCH` | `/api/chat/:appointmentId/read` | Mark inbound messages read |

## Delivery states

| Client | Backend fields |
|--------|----------------|
| `sending` | Optimistic local only |
| `sent` | Row created, `deliveredAt` null, `isRead` false |
| `delivered` | `deliveredAt` set (recipient socket online) |
| `read` | `isRead` true, `readAt` set |
| `failed` | Local only after timeout / nack |

## Database migration

`backend/prisma/migrations/20260831120000_chat_realtime_fields/migration.sql`

Adds `conversationId`, `receiverId`, `messageType`, `updatedAt`, `isRead`, `readAt`, `deliveredAt`, `clientMessageId` to `chat_messages`.

Existing rows are backfilled from the parent appointment (`conversationId` = patient id, `receiverId` = the other party). The migration aborts if a doctor user is missing so chat history is not deleted.

Apply with:

```bash
npx prisma db execute --file prisma/migrations/20260831120000_chat_realtime_fields/migration.sql
```

This local database was originally synced with `prisma db push` (no `_prisma_migrations` table), so `prisma migrate deploy` reports P3005. The SQL above is the source of truth for the new columns. After a production baseline exists, use `npx prisma migrate deploy`.

## Chat push notifications

FCM is handled by `chatNotificationService` (not chat controllers). Visible copy is always generic (`New message from Dr Xaadle` / `You have a new message.`) — never the message body.

Devices are stored in `device_tokens` (multiple per user). Register with `PATCH /api/auth/fcm-token` (`fcmToken`, `platform`, `deviceId`). Logout and `DELETE /api/auth/fcm-token` unregister the device. Invalid FCM tokens (`NotRegistered`, `InvalidRegistration`) are deleted.

Push is skipped when a recipient socket has `activeConversationId` equal to the conversation (they are viewing the thread). Otherwise FCM is sent so locked / backgrounded / other-app states still alert.

Notification data:

```json
{
  "type": "chat_message",
  "conversationId": "...",
  "messageId": "...",
  "senderId": "...",
  "appointmentId": "..."
}
```

Tapping the notification opens `/chat/:appointmentId`. Inbox rows include `unreadCount`; opening the conversation marks messages read and notifies the sender in real time.

Device-token SQL: `backend/prisma/migrations/20260831140000_device_tokens/migration.sql`

## Presence

Online / offline is derived from Socket.IO connect and disconnect on `/chat`. There is no polling. A user stays online while any of their devices still has a socket. The last disconnect persists `users.lastSeen`.

Watchers join `presence:{peerUserId}` during `join-chat` (patient watches the doctor; doctor watches the patient) and receive:

```json
{
  "userId": "...",
  "online": true,
  "lastSeen": null
}
```

SQL: `backend/prisma/migrations/20260831160000_user_last_seen/migration.sql`

The app shows `Online`, `Last seen recently` (under 10 minutes), or `Last seen today at 10:30 AM`.

## Typing

Typing is **not** stored. After access is verified, the client emits:

```json
{ "appointmentId": "..." }
```

on `typing:start` / `typing:stop`. The server forwards `typing` to the conversation room (excluding the sender). The client throttles start events to at most once every 2 seconds and debounce-stops after 2 seconds idle. The server also auto-stops after 6 seconds.

```json
{
  "conversationId": "...",
  "userId": "...",
  "role": "DOCTOR",
  "typing": true
}
```

UI copy is `Doctor is typing...` or `Patient is typing...`.

## Delivered receipts

When the recipient has any chat socket, the server sets `deliveredAt` and emits `message-delivered` to the sender. The recipient also emits `ack-delivered` with `{ "messageIds": ["..."] }` after it actually receives the payload (including missed-message sync). `markDelivered` only updates rows where `receiverId` is the authenticated user.

## Read receipts and unread counts

`join-chat` and `mark-read` call `markConversationRead`, which only updates inbound messages (`receiverId = authenticated user`) and sets `isRead`, `readAt`, and `deliveredAt`. Unread counts are grouped per `conversationId` (patient id). Opening a conversation zeros that inbox badge.

## Client → server events (continued)

### `ack-delivered`

```json
{ "messageIds": ["msg-1"] }
```

### `typing:start` / `typing:stop`

```json
{ "appointmentId": "..." }
```

### `presence` (server → client)

See Presence above. Also emitted as a snapshot to the joining socket.

