import { z } from 'zod';
import prisma from '../config/prisma';
import { hashPassword, comparePassword } from '../lib/password';
import { generateToken } from '../lib/jwt';
import { sendWelcomeEmail, sendResetCodeEmail } from '../lib/email';
import { Role } from '../generated/prisma/enums';

export const RegisterSchema = z.object({
  fullName: z.string().min(2).max(100),
  phone: z.string().min(8).max(20),
  email: z.string().email().optional(),
  password: z
    .string()
    .min(8, 'Password must be at least 8 characters')
    .regex(/[A-Z]/, 'Must contain at least one uppercase letter')
    .regex(/[0-9]/, 'Must contain at least one number'),
});

export const LoginSchema = z.object({
  phone: z.string().min(8).max(20),
  password: z.string().min(1),
});

export const FcmTokenSchema = z.object({
  fcmToken: z.string().min(1),
});

export const ForgotPasswordSchema = z.object({
  email: z.string().email(),
});

export const ResetPasswordSchema = z.object({
  email: z.string().email(),
  code: z.string().length(6),
  newPassword: z.string().min(6),
});

export type RegisterInput = z.infer<typeof RegisterSchema>;
export type LoginInput = z.infer<typeof LoginSchema>;
export type ForgotPasswordInput = z.infer<typeof ForgotPasswordSchema>;
export type ResetPasswordInput = z.infer<typeof ResetPasswordSchema>;

export const authService = {
  register: async (data: RegisterInput) => {
    const existing = await prisma.user.findFirst({
      where: {
        OR: [
          { phone: data.phone },
          ...(data.email ? [{ email: data.email }] : []),
        ],
      },
    });

    if (existing) throw new Error('User already exists.');

    const hashedPassword = await hashPassword(data.password);

    const user = await prisma.user.create({
      data: {
        fullName: data.fullName,
        phone: data.phone,
        email: data.email,
        password: hashedPassword,
        role: Role.PATIENT,
      },
      select: {
        id: true,
        fullName: true,
        phone: true,
        email: true,
        role: true,
        createdAt: true,
      },
    });

    const token = generateToken({
      id: user.id,
      role: user.role,
      phone: user.phone,
    });

    // Fire and forget
    if (user.email) {
      sendWelcomeEmail(user.email, user.fullName);
    }

    return { user, token };
  },

  login: async (data: LoginInput) => {
    const user = await prisma.user.findUnique({
      where: { phone: data.phone },
      include: {
        doctorProfile: {
          select: {
            id: true,
            specialization: true,
            rating: true,
            consultationFee: true,
          },
        },
      },
    });

    if (!user) throw new Error('Invalid phone or password.');

    const isMatch = await comparePassword(data.password, user.password);
    if (!isMatch) throw new Error('Invalid phone or password.');

    const token = generateToken({
      id: user.id,
      role: user.role,
      phone: user.phone,
    });

    const { password: _pw, ...safeUser } = user;
    return { user: safeUser, token };
  },

  logout: async () => {
    return null;
  },

  getMe: async (userId: string) => {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        fullName: true,
        phone: true,
        email: true,
        role: true,
        fcmToken: true,
        createdAt: true,
        updatedAt: true,
        doctorProfile: {
          include: { availability: { where: { isActive: true } } },
        },
      },
    });

    if (!user) throw new Error('User not found.');
    return user;
  },

  updateFcmToken: async (userId: string, fcmToken: string) => {
    return prisma.user.update({
      where: { id: userId },
      data: { fcmToken },
      select: { id: true, fcmToken: true },
    });
  },

  forgotPassword: async (data: ForgotPasswordInput) => {
    const user = await prisma.user.findUnique({
      where: { email: data.email },
    });

    if (!user) throw new Error('User with this email does not exist.');

    await prisma.passwordResetCode.updateMany({
      where: { email: data.email, used: false },
      data: { used: true },
    });

    const code = Math.floor(100000 + Math.random() * 900000).toString();

    await prisma.passwordResetCode.create({
      data: {
        email: data.email,
        code,
        expiresAt: new Date(Date.now() + 10 * 60 * 1000),
      },
    });

    // Fire and forget
    sendResetCodeEmail(data.email, code);

    return { message: 'Reset code sent to your email.' };
  },

  resetPassword: async (data: ResetPasswordInput) => {
    const resetCode = await prisma.passwordResetCode.findFirst({
      where: {
        email: data.email,
        code: data.code,
        used: false,
        expiresAt: { gt: new Date() },
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!resetCode) throw new Error('Invalid or expired reset code.');

    const hashedPassword = await hashPassword(data.newPassword);

    await prisma.user.update({
      where: { email: data.email },
      data: { password: hashedPassword },
    });

    await prisma.passwordResetCode.update({
      where: { id: resetCode.id },
      data: { used: true },
    });

    return { message: 'Password reset successfully.' };
  },
};