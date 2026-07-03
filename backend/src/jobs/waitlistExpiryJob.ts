import cron from 'node-cron';
import prisma from '../config/prisma';

export const startWaitlistExpiryJob = (): void => {
  // Expire notified waitlist entries ignored for 24h — runs every 15 min
  cron.schedule('*/15 * * * *', async () => {
    try {
      const cutoff = new Date(Date.now() - 24 * 60 * 60 * 1000);

      const { count } = await prisma.slotWaitlist.updateMany({
        where: {
          status: 'NOTIFIED',
          notifiedAt: { lt: cutoff },
        },
        data: { status: 'CANCELLED' },
      });

      if (count > 0) {
        console.log(`[WaitlistExpiry] Expired ${count} ignored waitlist entries`);
      }
    } catch (err) {
      console.error('[WaitlistExpiry]', err);
    }
  });
};
