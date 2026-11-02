import { getIO } from '../config/socket';
import { userRoom } from '../socket/roomUtils';

export type RealtimeNotificationPayload = {
  id?: string;
  userId: string;
  title: string;
  body: string;
  appointmentId?: string;
  type: string;
  createdAt?: string;
  /** Extra fields for clients (scheduledAt, prescriptionId, patientName, …). */
  data?: Record<string, unknown>;
};

/**
 * Push a live in-app notification to a user's main socket room.
 * Safe no-op if Socket.IO is not ready.
 */
export function emitRealtimeNotification(
  payload: RealtimeNotificationPayload,
): void {
  try {
    getIO().to(userRoom(payload.userId)).emit('notification:new', {
      id: payload.id,
      title: payload.title,
      body: payload.body,
      appointmentId: payload.appointmentId,
      type: payload.type,
      createdAt: payload.createdAt ?? new Date().toISOString(),
      ...(payload.data ?? {}),
    });
  } catch (_) {
    // Socket may not be initialized in tests / early boot.
  }
}
