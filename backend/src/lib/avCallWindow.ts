export const AV_CALL_FOLLOW_UP_MS = 24 * 60 * 60 * 1000;

export const AV_CALL_WINDOW_ENDED_MESSAGE =
  "Call window ended. Book a new appointment to start an audio or video call.";

export type AvCallAppointment = {
  status: string;
  completedAt?: Date | null;
};

/**
 * Audio/video is allowed while APPROVED, or COMPLETED within 24h of completedAt.
 * Chat remains independent of this gate.
 */
export function canPlaceAvCall(
  appointment: AvCallAppointment,
  now: Date = new Date(),
): boolean {
  if (appointment.status === "APPROVED") {
    return true;
  }

  if (appointment.status === "COMPLETED") {
    const completedAt = appointment.completedAt;
    if (!completedAt) {
      return false;
    }
    return now.getTime() - completedAt.getTime() <= AV_CALL_FOLLOW_UP_MS;
  }

  return false;
}

export function assertAvCallAllowed(
  appointment: AvCallAppointment,
  now: Date = new Date(),
): void {
  if (!canPlaceAvCall(appointment, now)) {
    throw new Error(AV_CALL_WINDOW_ENDED_MESSAGE);
  }
}

/** Attach canPlaceAvCall for Flutter without inventing medical fields. */
export function withAvCallFields<T extends AvCallAppointment>(
  appointment: T,
  now: Date = new Date(),
): T & { canPlaceAvCall: boolean } {
  return {
    ...appointment,
    canPlaceAvCall: canPlaceAvCall(appointment, now),
  };
}

export function withAvCallFieldsList<T extends AvCallAppointment>(
  appointments: T[],
  now: Date = new Date(),
): Array<T & { canPlaceAvCall: boolean }> {
  return appointments.map((appointment) => withAvCallFields(appointment, now));
}
