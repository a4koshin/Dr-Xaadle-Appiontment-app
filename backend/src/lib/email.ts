import nodemailer from "nodemailer";
import type { SendMailOptions } from "nodemailer";
import { env } from "../config/env";

const isEmailConfigured = Boolean(env.EMAIL_USER && env.EMAIL_PASS);

const transporter = isEmailConfigured
  ? nodemailer.createTransport({
      host: "send.one.com",
      port: 587,
      secure: false,
      auth: {
        user: env.EMAIL_USER,
        pass: env.EMAIL_PASS,
      },
    })
  : null;

async function safeSendMail(options: SendMailOptions): Promise<void> {
  if (!transporter) {
    console.warn("Email skipped: EMAIL_USER or EMAIL_PASS not configured.");
    return;
  }

  try {
    await transporter.sendMail(options);
  } catch (err) {
    console.error("Email send failed:", err);
  }
}

export const sendWelcomeEmail = async (email: string, fullName: string) => {
  await safeSendMail({
    from: `"Dr-xaadle" <${env.EMAIL_USER}>`,
    to: email,
    subject: "Welcome to Dr-xaadle",
    html: `
      <div style="margin:0;padding:20px;background:#f5f7fb;font-family:Arial,sans-serif;">
        <div style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:16px;padding:35px 28px;text-align:center;box-shadow:0 4px 20px rgba(0,0,0,0.06);">
          <h1 style="margin:0;font-size:28px;font-weight:800;color:#1e2b3c;">
            Welcome to Dr-xaadle
          </h1>

          <p style="margin:20px 0;font-size:16px;line-height:1.6;color:#6b7280;">
            Dear ${fullName}, your account has been created successfully.
          </p>

          <p style="font-size:15px;line-height:1.6;color:#6b7280;">
            You can now book doctor appointments, manage your profile, and receive appointment updates.
          </p>

          <p style="margin-top:28px;font-size:14px;color:#9aa4b2;">
            Thank you for choosing Dr-xaadle.
          </p>
        </div>
      </div>
    `,
  });
};

export const sendResetCodeEmail = async (email: string, code: string) => {
  await safeSendMail({
    from: `"Dr-xaadle" <${env.EMAIL_USER}>`,
    to: email,
    subject: "Dr-xaadle Password Reset Verification Code",
    html: `
      <div style="margin:0;padding:20px;background:#f5f7fb;font-family:Arial,sans-serif;">
        <div style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:16px;padding:40px 30px;text-align:center;box-shadow:0 4px 20px rgba(0,0,0,0.06);">
          <h1 style="margin:0;font-size:30px;font-weight:800;color:#1e2b3c;">
            Dr-xaadle OTP Verification
          </h1>

          <p style="margin:20px 0 35px;font-size:16px;line-height:1.6;color:#6b7280;">
            Dear Patient, use the code below to reset your password.
          </p>

          <div style="font-size:42px;font-weight:800;letter-spacing:10px;color:#1e2b3c;margin-bottom:30px;">
            ${code}
          </div>

          <p style="font-size:14px;color:#9aa4b2;margin:0;">
            This code expires in 10 minutes.
          </p>
        </div>
      </div>
    `,
  });
};

export const sendAppointmentReminderEmail = async (
  to: string,
  patientName: string,
  scheduledAt: string,
  minutesBefore: number,
) => {
  await safeSendMail({
    from: `"Dr-xaadle" <${env.EMAIL_USER}>`,
    to,
    subject: `Reminder: Your appointment is in ${minutesBefore} minutes — Dr-xaadle`,
    html: `
      <div style="margin:0;padding:20px;background:#f5f7fb;font-family:Arial,sans-serif;">
        <div style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:16px;padding:35px 28px;text-align:center;box-shadow:0 4px 20px rgba(0,0,0,0.06);">
          <h1 style="margin:0;font-size:26px;font-weight:800;color:#1e2b3c;">
            Appointment Reminder
          </h1>

          <p style="margin:20px 0;font-size:16px;line-height:1.6;color:#6b7280;">
            Dear ${patientName}, your appointment is coming up soon.
          </p>

          <div style="background:#f0f4ff;border-radius:10px;padding:16px;margin:24px 0;">
            <p style="margin:0 0 8px;font-size:22px;font-weight:800;color:#1e2b3c;">
              In ${minutesBefore} minutes
            </p>
            <p style="margin:0;font-size:15px;color:#6b7280;">
              ${scheduledAt}
            </p>
          </div>

          <p style="font-size:14px;color:#9aa4b2;margin:0;">
            Please be ready for your consultation on Dr-xaadle.
          </p>
        </div>
      </div>
    `,
  });
};

export const sendDoctorReminderEmail = async (
  to: string,
  patientName: string,
  scheduledAt: string,
  minutesBefore: number,
) => {
  await safeSendMail({
    from: `"Dr-xaadle" <${env.EMAIL_USER}>`,
    to,
    subject: `Upcoming appointment in ${minutesBefore} minutes — Dr-xaadle`,
    html: `
      <div style="margin:0;padding:20px;background:#f5f7fb;font-family:Arial,sans-serif;">
        <div style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:16px;padding:35px 28px;text-align:center;box-shadow:0 4px 20px rgba(0,0,0,0.06);">
          <h1 style="margin:0;font-size:26px;font-weight:800;color:#1e2b3c;">
            Upcoming Appointment
          </h1>

          <p style="margin:20px 0;font-size:16px;line-height:1.6;color:#6b7280;">
            You have an appointment with <strong>${patientName}</strong> coming up.
          </p>

          <div style="background:#f0f4ff;border-radius:10px;padding:16px;margin:24px 0;">
            <p style="margin:0 0 8px;font-size:22px;font-weight:800;color:#1e2b3c;">
              In ${minutesBefore} minutes
            </p>
            <p style="margin:0;font-size:15px;color:#6b7280;">
              ${scheduledAt}
            </p>
          </div>

          <p style="font-size:14px;color:#9aa4b2;margin:0;">
            Please be ready to receive your patient on Dr-xaadle.
          </p>
        </div>
      </div>
    `,
  });
};

export const sendAppointmentConfirmationEmail = async (
  email: string,
  fullName: string,
  scheduledAt: string,
  doctorName: string,
) => {
  await safeSendMail({
    from: `"Dr-xaadle" <${env.EMAIL_USER}>`,
    to: email,
    subject: "Appointment Confirmed — Dr-xaadle",
    html: `
      <div style="margin:0;padding:20px;background:#f5f7fb;font-family:Arial,sans-serif;">
        <div style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:16px;padding:35px 28px;text-align:center;box-shadow:0 4px 20px rgba(0,0,0,0.06);">
          <h1 style="margin:0;font-size:26px;font-weight:800;color:#1e2b3c;">
            Appointment Confirmed
          </h1>

          <p style="margin:20px 0;font-size:16px;line-height:1.6;color:#6b7280;">
            Dear ${fullName}, your appointment with <strong>Dr. ${doctorName}</strong> has been approved.
          </p>

          <div style="background:#f0f4ff;border-radius:10px;padding:16px;margin:24px 0;text-align:left;">
            <p style="margin:0 0 8px;font-size:14px;color:#6b7280;"><strong>Date &amp; time</strong></p>
            <p style="margin:0;font-size:18px;font-weight:800;color:#1e2b3c;">${scheduledAt}</p>
          </div>

          <p style="font-size:14px;color:#9aa4b2;margin:0;">
            Open the Dr-xaadle app when it's time for your video consultation.
          </p>
        </div>
      </div>
    `,
  });
};

export const sendNewAppointmentEmail = async (
  doctorEmail: string,
  patientName: string,
  scheduledAt: string,
) => {
  await safeSendMail({
    from: `"Dr-xaadle" <${env.EMAIL_USER}>`,
    to: doctorEmail,
    subject: "New Appointment Booking — Dr-xaadle",
    html: `
      <div style="margin:0;padding:20px;background:#f5f7fb;font-family:Arial,sans-serif;">
        <div style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:16px;padding:35px 28px;text-align:center;box-shadow:0 4px 20px rgba(0,0,0,0.06);">
          <h1 style="margin:0;font-size:26px;font-weight:800;color:#1e2b3c;">
            New Appointment Request
          </h1>

          <p style="margin:20px 0;font-size:16px;line-height:1.6;color:#6b7280;">
            A new appointment has been booked by <strong>${patientName}</strong>.
          </p>

          <div style="background:#f0f4ff;border-radius:10px;padding:16px;margin:24px 0;">
            <p style="margin:0;font-size:15px;color:#1e2b3c;">
              <strong>Scheduled:</strong> ${scheduledAt}
            </p>
          </div>

          <p style="font-size:14px;color:#9aa4b2;margin:0;">
            Please log in to Dr-xaadle to review and approve the appointment.
          </p>
        </div>
      </div>
    `,
  });
};
