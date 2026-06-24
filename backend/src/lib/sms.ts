import { env } from '../config/env';

const normalizePhone = (phone: string) => phone.trim().replace(/\s+/g, '');

/** Fixed OTP used in development until Hormuud SMS is integrated. */
export const DEV_OTP_CODE = '000000';

export const usesDevelopmentOtp = () => env.NODE_ENV !== 'production';

export const generateOtpCode = () => {
  if (usesDevelopmentOtp()) {
    return DEV_OTP_CODE;
  }
  return Math.floor(100000 + Math.random() * 900000).toString();
};

export const isDevelopmentOtpAcceptable = (code: string) =>
  usesDevelopmentOtp() && code === DEV_OTP_CODE;

export const sendPhoneOtpSms = async (phone: string, code: string) => {
  const to = normalizePhone(phone);
  const message = `Your Dr-xaadle verification code is ${code}. It expires in 10 minutes.`;

  if (
    env.TWILIO_ACCOUNT_SID &&
    env.TWILIO_AUTH_TOKEN &&
    env.TWILIO_PHONE_NUMBER
  ) {
    const credentials = Buffer.from(
      `${env.TWILIO_ACCOUNT_SID}:${env.TWILIO_AUTH_TOKEN}`,
    ).toString('base64');

    const body = new URLSearchParams({
      To: to,
      From: env.TWILIO_PHONE_NUMBER,
      Body: message,
    });

    const response = await fetch(
      `https://api.twilio.com/2010-04-01/Accounts/${env.TWILIO_ACCOUNT_SID}/Messages.json`,
      {
        method: 'POST',
        headers: {
          Authorization: `Basic ${credentials}`,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: body.toString(),
      },
    );

    if (!response.ok) {
      const errorText = await response.text();
      throw new Error(`Failed to send SMS: ${errorText}`);
    }

    return;
  }

  if (env.NODE_ENV === 'production') {
    throw new Error('SMS provider is not configured.');
  }

  console.log(
    `[DEV SMS] To: ${to} | Use code: ${DEV_OTP_CODE} (development mode)`,
  );
};
