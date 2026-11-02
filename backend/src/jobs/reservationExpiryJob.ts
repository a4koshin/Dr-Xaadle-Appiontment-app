import cron from 'node-cron';
import { appointmentService } from '../services/appointmentService';

/**
 * Expires unpaid PENDING_PAYMENT reservations after the 10-minute hold.
 * Runs every minute so slots are released promptly without depending on the app.
 */
export const startReservationExpiryJob = (): void => {
  cron.schedule('* * * * *', async () => {
    try {
      const count = await appointmentService.expireUnpaidReservations();
      if (count > 0) {
        console.log(
          `[ReservationExpiry] Expired ${count} unpaid reservation(s)`,
        );
      }
    } catch (err) {
      console.error('[ReservationExpiry]', err);
    }
  });
};
