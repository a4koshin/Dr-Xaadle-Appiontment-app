import { z } from 'zod';
import crypto from 'crypto';
import { OAuth2Client } from 'google-auth-library';
import prisma from '../config/prisma';
import { env } from '../config/env';
import { hashPassword, comparePassword } from '../lib/password';
import { generateToken, generateRefreshToken } from '../lib/jwt';
import { sendWelcomeEmail, sendResetCodeEmail } from '../lib/email';
import { Role } from '../generated/prisma/enums';

const googleClient = new OAuth2Client();

/** iOS, Android, and Web OAuth client IDs accepted as idToken audiences. */
const googleTokenAudiences = (): string[] => {
  const audiences: string[] = [];
  if (env.GOOGLE_CLIENT_ID_IOS) audiences.push(env.GOOGLE_CLIENT_ID_IOS);
  if (env.GOOGLE_CLIENT_ID_ANDRIOD) audiences.push(env.GOOGLE_CLIENT_ID_ANDRIOD);
  if (env.GOOGLE_WEB_CLIENT_ID) audiences.push(env.GOOGLE_WEB_CLIENT_ID);
  return audiences;
};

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

export const RefreshTokenSchema = z.object({
  refreshToken: z.string().min(1),
});

export const LogoutSchema = z.object({
  refreshToken: z.string().min(1).optional(),
  logoutAll: z.boolean().optional(),
});

export const GoogleAuthSchema = z.object({
  idToken: z.string().min(1),
});

export const UpdateProfileSchema = z.object({
  fullName: z.string().min(2).max(100),
  phone: z.string().min(8).max(20),
  email: z.union([z.string().email(), z.literal('')]).optional(),
});

export type RegisterInput = z.infer<typeof RegisterSchema>;
export type LoginInput = z.infer<typeof LoginSchema>;
export type ForgotPasswordInput = z.infer<typeof ForgotPasswordSchema>;
export type ResetPasswordInput = z.infer<typeof ResetPasswordSchema>;
export type UpdateProfileInput = z.infer<typeof UpdateProfileSchema>;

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

    const accessToken = generateToken({ id: user.id, role: user.role, phone: user.phone });
    const { token: refreshToken, expiresAt } = generateRefreshToken();

    await prisma.$transaction([
      prisma.refreshToken.create({
        data: { userId: user.id, token: refreshToken, expiresAt },
      }),
      prisma.user.update({
        where: { id: user.id },
        data: { lastToken: accessToken },
      }),
    ]);

    if (user.email) {
      sendWelcomeEmail(user.email, user.fullName);
    }

    return { user, accessToken, refreshToken };
  },

  login: async (data: LoginInput) => {
    const user = await prisma.user.findUnique({
      where: { phone: data.phone },
      include: {
        doctorProfile: {
          select: {
            id: true,
            userId: true,
            bio: true,
            specialization: true,
            experienceYears: true,
            rating: true,
            consultationFee: true,
            avatarUrl: true,
            availability: { where: { isActive: true } },
          },
        },
      },
    });

    if (!user) throw new Error('Invalid phone or password.');

    const isMatch = await comparePassword(data.password, user.password);
    if (!isMatch) throw new Error('Invalid phone or password.');

    const accessToken = generateToken({ id: user.id, role: user.role, phone: user.phone });
    const { token: refreshToken, expiresAt } = generateRefreshToken();

    await prisma.$transaction([
      prisma.refreshToken.create({
        data: { userId: user.id, token: refreshToken, expiresAt },
      }),
      prisma.user.update({
        where: { id: user.id },
        data: { lastToken: accessToken },
      }),
    ]);

    const { password: _pw, ...safeUser } = user;
    return { user: safeUser, accessToken, refreshToken };
  },

  logout: async (
    userId: string,
    accessToken?: string,
    refreshToken?: string,
    logoutAll?: boolean,
  ) => {
    const tokensToBlacklist = new Set<string>();
    if (accessToken) tokensToBlacklist.add(accessToken);

    if (logoutAll) {
      const user = await prisma.user.findUnique({
        where: { id: userId },
        select: { lastToken: true },
      });
      if (user?.lastToken) tokensToBlacklist.add(user.lastToken);
      await prisma.refreshToken.deleteMany({ where: { userId } });
    } else if (refreshToken) {
      await prisma.refreshToken.deleteMany({ where: { token: refreshToken } });
    }

    if (tokensToBlacklist.size > 0) {
      await prisma.tokenBlacklist.createMany({
        data: [...tokensToBlacklist].map((token) => ({ userId, token })),
        skipDuplicates: true,
      });
    }

    return null;
  },

  refreshAccessToken: async (refreshToken: string) => {
    const stored = await prisma.refreshToken.findUnique({
      where: { token: refreshToken },
      include: { user: { select: { id: true, role: true, phone: true } } },
    });

    if (!stored) throw new Error('Invalid refresh token.');
    if (stored.expiresAt < new Date()) {
      await prisma.refreshToken.delete({ where: { id: stored.id } });
      throw new Error('Refresh token expired. Please log in again.');
    }

    // Rotate: delete old, issue new
    await prisma.refreshToken.delete({ where: { id: stored.id } });

    const { token: newRefreshToken, expiresAt } = generateRefreshToken();
    await prisma.refreshToken.create({
      data: { userId: stored.userId, token: newRefreshToken, expiresAt },
    });

    const accessToken = generateToken({
      id: stored.user.id,
      role: stored.user.role,
      phone: stored.user.phone,
    });

    return { accessToken, refreshToken: newRefreshToken };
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

  updateProfile: async (userId: string, data: UpdateProfileInput) => {
    const phoneTaken = await prisma.user.findFirst({
      where: { phone: data.phone, id: { not: userId } },
    });
    if (phoneTaken) throw new Error('Phone number already in use.');

    const email = data.email?.trim() || null;
    if (email) {
      const emailTaken = await prisma.user.findFirst({
        where: { email, id: { not: userId } },
      });
      if (emailTaken) throw new Error('Email already in use.');
    }

    return prisma.user.update({
      where: { id: userId },
      data: {
        fullName: data.fullName,
        phone: data.phone,
        email,
      },
      select: {
        id: true,
        fullName: true,
        phone: true,
        email: true,
        role: true,
        createdAt: true,
        updatedAt: true,
      },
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

  googleAuth: async (idToken: string) => {
    const audiences = googleTokenAudiences();
    if (!audiences.length) {
      throw new Error('Google sign-in is not configured.');
    }

    let payload;
    try {
      const ticket = await googleClient.verifyIdToken({
        idToken,
        audience: audiences,
      });
      payload = ticket.getPayload();
    } catch {
      throw new Error('Invalid Google token.');
    }

    if (!payload?.email) {
      throw new Error('Google account must have a verified email.');
    }

    const email = payload.email.toLowerCase();
    const fullName = payload.name?.trim() || email.split('@')[0];

    let user = await prisma.user.findUnique({
      where: { email },
      include: {
        doctorProfile: {
          select: {
            id: true,
            userId: true,
            bio: true,
            specialization: true,
            experienceYears: true,
            rating: true,
            consultationFee: true,
            avatarUrl: true,
            availability: { where: { isActive: true } },
          },
        },
      },
    });

    let isNewUser = false;

    if (!user) {
      isNewUser = true;
      const randomPassword = crypto.randomBytes(32).toString('hex');
      const hashedPassword = await hashPassword(randomPassword);
      const googleSub = payload.sub ?? crypto.randomUUID();
      const placeholderPhone = `google_${googleSub}`;

      user = await prisma.user.create({
        data: {
          fullName,
          email,
          phone: placeholderPhone,
          password: hashedPassword,
          role: Role.PATIENT,
        },
        include: {
          doctorProfile: {
            select: {
              id: true,
              userId: true,
              bio: true,
              specialization: true,
              experienceYears: true,
              rating: true,
              consultationFee: true,
              avatarUrl: true,
              availability: { where: { isActive: true } },
            },
          },
        },
      });

      sendWelcomeEmail(email, fullName);
    }

    const token = generateToken({
      id: user.id,
      role: user.role,
      phone: user.phone,
    });
    const { token: refreshToken, expiresAt } = generateRefreshToken();

    await prisma.$transaction([
      prisma.refreshToken.create({
        data: { userId: user.id, token: refreshToken, expiresAt },
      }),
      prisma.user.update({
        where: { id: user.id },
        data: { lastToken: token },
      }),
    ]);

    const { password: _pw, ...safeUser } = user;

    return {
      user: safeUser,
      token,
      refreshToken,
      isNewUser,
    };
  },
};
