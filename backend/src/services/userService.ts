import { z } from 'zod';
import crypto from 'crypto';
import { OAuth2Client } from 'google-auth-library';
import prisma from '../config/prisma';
import { env } from '../config/env';
import { hashPassword, comparePassword } from '../lib/password';
import { generateToken, generateRefreshToken, generatePhoneVerificationToken, verifyPhoneVerificationToken } from '../lib/jwt';
import { sendWelcomeEmail, sendResetCodeEmail } from '../lib/email';
import { sendPhoneOtpSms, generateOtpCode, isDevelopmentOtpAcceptable } from '../lib/sms';
import { normalizePhone, phoneLookupVariants } from '../lib/phone';
import { Role } from '../generated/prisma/enums';
import { chatNotificationService } from './chatNotificationService';
import { voipTokenService } from './voipTokenService';

/** Only keep real uploaded photos — ignore generated placeholders. */
const sanitizeUploadedAvatarUrl = (
  avatarUrl?: string | null,
): string | null => {
  if (!avatarUrl?.trim()) {
    return null;
  }
  if (avatarUrl.includes('dicebear.com')) {
    return null;
  }
  return avatarUrl.trim();
};

const withDisplayAvatars = <
  T extends {
    avatarUrl?: string | null;
    doctorProfile?: { avatarUrl?: string | null } | null;
  },
>(
  user: T,
): T => {
  const userAvatar = sanitizeUploadedAvatarUrl(user.avatarUrl);
  const doctorAvatar = sanitizeUploadedAvatarUrl(
    user.doctorProfile?.avatarUrl,
  );
  return {
    ...user,
    avatarUrl: userAvatar ?? doctorAvatar,
    doctorProfile: user.doctorProfile
      ? {
          ...user.doctorProfile,
          avatarUrl: doctorAvatar ?? userAvatar,
        }
      : user.doctorProfile,
  };
};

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
  phoneVerificationToken: z.string().min(1),
  fullName: z.string().min(2).max(100),
  email: z.string().email(),
  password: z
    .string()
    .min(8, 'Password must be at least 8 characters')
    .regex(/[A-Z]/, 'Must contain at least one uppercase letter')
    .regex(/[0-9]/, 'Must contain at least one number'),
});

export const SendPhoneOtpSchema = z.object({
  phone: z.string().min(8).max(20),
  purpose: z.enum(['login', 'register']),
});

export const VerifyPhoneOtpSchema = z.object({
  phone: z.string().min(8).max(20),
  code: z.string().length(6),
  purpose: z.enum(['login', 'register']),
});

export const FcmTokenSchema = z.object({
  fcmToken: z.string().min(1),
  platform: z.enum(['ios', 'android']).optional(),
  deviceId: z.string().min(1).max(128).optional(),
});

export const VoipTokenSchema = z.object({
  token: z.string().min(1),
  deviceId: z.string().min(1).max(128).optional(),
});

export const UnregisterVoipTokenSchema = z.preprocess(
  (value) => (value && typeof value === 'object' ? value : {}),
  z.object({
    token: z.string().min(1).optional(),
    deviceId: z.string().min(1).max(128).optional(),
  }),
);

export const UnregisterFcmTokenSchema = z.preprocess(
  (value) => (value && typeof value === 'object' ? value : {}),
  z.object({
    fcmToken: z.string().min(1).optional(),
    deviceId: z.string().min(1).max(128).optional(),
  }),
);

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
  fcmToken: z.string().min(1).optional(),
  deviceId: z.string().min(1).max(128).optional(),
});

export const GoogleAuthSchema = z.object({
  idToken: z.string().min(1),
});

export const UpdateProfileSchema = z.object({
  fullName: z.string().min(2).max(100),
  phone: z.string().min(8).max(20),
  email: z.union([z.string().email(), z.literal('')]).optional(),
  avatarUrl: z.string().url().optional(),
});

export const DeleteAccountSchema = z.object({
  confirm: z.literal(true, {
    message: 'Account deletion must be confirmed.',
  }),
  password: z.string().min(1).optional(),
});

export type RegisterInput = z.infer<typeof RegisterSchema>;
export type SendPhoneOtpInput = z.infer<typeof SendPhoneOtpSchema>;
export type VerifyPhoneOtpInput = z.infer<typeof VerifyPhoneOtpSchema>;
export type ForgotPasswordInput = z.infer<typeof ForgotPasswordSchema>;
export type ResetPasswordInput = z.infer<typeof ResetPasswordSchema>;
export type UpdateProfileInput = z.infer<typeof UpdateProfileSchema>;

const findUserForLogin = async (phone: string) => {
  const variants = phoneLookupVariants(phone);

  return prisma.user.findFirst({
    where: { phone: { in: variants }, deletedAt: null },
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
};

const findUserByPhone = async (phone: string) => {
  const variants = phoneLookupVariants(phone);
  return prisma.user.findFirst({
    where: { phone: { in: variants }, deletedAt: null },
  });
};

const ensureNormalizedPhone = async (userId: string, phone: string) => {
  const normalized = normalizePhone(phone);
  await prisma.user.update({
    where: { id: userId },
    data: { phone: normalized },
  });
  return normalized;
};

const issueAuthTokens = async (user: { id: string; role: Role; phone: string }) => {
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

  return { accessToken, refreshToken };
};

const revokeUserSessions = async (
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
};

export const authService = {
  sendPhoneOtp: async (data: SendPhoneOtpInput) => {
    const phone = normalizePhone(data.phone);
    const existing = await findUserByPhone(phone);

    if (data.purpose === 'login' && !existing) {
      throw new Error('No account found with this phone number.');
    }

    if (data.purpose === 'register' && existing) {
      throw new Error('Phone number is already registered.');
    }

    await prisma.phoneVerificationCode.updateMany({
      where: {
        phone: { in: phoneLookupVariants(phone) },
        purpose: data.purpose,
        used: false,
      },
      data: { used: true },
    });

    const code = generateOtpCode();

    await prisma.phoneVerificationCode.create({
      data: {
        phone,
        code,
        purpose: data.purpose,
        expiresAt: new Date(Date.now() + 10 * 60 * 1000),
      },
    });

    await sendPhoneOtpSms(phone, code);

    return { message: 'Verification code sent to your phone.' };
  },

  verifyPhoneOtp: async (data: VerifyPhoneOtpInput) => {
    const phone = normalizePhone(data.phone);

    if (!isDevelopmentOtpAcceptable(data.code)) {
      const verification = await prisma.phoneVerificationCode.findFirst({
        where: {
          phone: { in: phoneLookupVariants(phone) },
          code: data.code,
          purpose: data.purpose,
          used: false,
          expiresAt: { gt: new Date() },
        },
        orderBy: { createdAt: 'desc' },
      });

      if (!verification) {
        throw new Error('Invalid or expired verification code.');
      }

      await prisma.phoneVerificationCode.update({
        where: { id: verification.id },
        data: { used: true },
      });
    }

    if (data.purpose === 'register') {
      const phoneVerificationToken = generatePhoneVerificationToken(phone);
      return { phone, phoneVerificationToken };
    }

    const user = await findUserForLogin(phone);
    if (!user) {
      throw new Error('No account found with this phone number.');
    }

    if (user.phone !== phone) {
      await ensureNormalizedPhone(user.id, phone);
      user.phone = phone;
    }

    const { accessToken, refreshToken } = await issueAuthTokens(user);
    const { password: _pw, ...safeUser } = user;

    return {
      user: withDisplayAvatars({
        ...safeUser,
        avatarUrl: sanitizeUploadedAvatarUrl(safeUser.avatarUrl),
      }),
      accessToken,
      refreshToken,
    };
  },

  register: async (data: RegisterInput) => {
    const { phone } = verifyPhoneVerificationToken(data.phoneVerificationToken);
    const normalizedPhone = normalizePhone(phone);

    const existing = await prisma.user.findFirst({
      where: {
        deletedAt: null,
        OR: [
          { phone: { in: phoneLookupVariants(normalizedPhone) } },
          { email: data.email },
        ],
      },
    });

    if (existing) throw new Error('User already exists.');

    const hashedPassword = await hashPassword(data.password);

    const user = await prisma.user.create({
      data: {
        fullName: data.fullName,
        phone: normalizedPhone,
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
        avatarUrl: true,
        createdAt: true,
      },
    });

    const { accessToken, refreshToken } = await issueAuthTokens(user);

    sendWelcomeEmail(user.email!, user.fullName);

    return { user, accessToken, refreshToken };
  },

  logout: async (
    userId: string,
    accessToken?: string,
    refreshToken?: string,
    logoutAll?: boolean,
    device?: { fcmToken?: string; deviceId?: string },
  ) => {
    if (logoutAll) {
      await chatNotificationService.unregisterAllDeviceTokens(userId);
      await voipTokenService.unregisterAll(userId);
    } else {
      await chatNotificationService.unregisterDeviceToken(userId, {
        token: device?.fcmToken,
        deviceId: device?.deviceId,
      });
      await voipTokenService.unregister(userId, {
        deviceId: device?.deviceId,
      });
    }
    await revokeUserSessions(userId, accessToken, refreshToken, logoutAll);
    return null;
  },

  refreshAccessToken: async (refreshToken: string) => {
    const stored = await prisma.refreshToken.findUnique({
      where: { token: refreshToken },
      include: { user: { select: { id: true, role: true, phone: true, deletedAt: true } } },
    });

    if (!stored) throw new Error('Invalid refresh token.');
    if (stored.user.deletedAt) {
      await prisma.refreshToken.delete({ where: { id: stored.id } });
      throw new Error('Account has been deleted. Please register again.');
    }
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
        avatarUrl: true,
        deletedAt: true,
        createdAt: true,
        updatedAt: true,
        doctorProfile: {
          include: { availability: { where: { isActive: true } } },
        },
      },
    });

    if (!user || user.deletedAt) throw new Error('User not found.');
    const { deletedAt: _deletedAt, ...safeUser } = user;
    return withDisplayAvatars(safeUser);
  },

  updateFcmToken: async (
    userId: string,
    fcmToken: string,
    options: { platform?: string; deviceId?: string } = {},
  ) => {
    const device = await chatNotificationService.registerDeviceToken(userId, {
      token: fcmToken,
      platform: options.platform,
      deviceId: options.deviceId,
    });
    return {
      id: userId,
      fcmToken: device.token,
      platform: device.platform,
      deviceId: device.deviceId,
    };
  },

  updateVoipToken: async (
    userId: string,
    token: string,
    options: { deviceId?: string } = {},
  ) => {
    const device = await voipTokenService.register(userId, {
      token,
      deviceId: options.deviceId,
    });
    return {
      id: userId,
      token: device.token,
      deviceId: device.deviceId,
    };
  },

  unregisterVoipToken: async (
    userId: string,
    options: { token?: string; deviceId?: string } = {},
  ) => {
    await voipTokenService.unregister(userId, options);
    return null;
  },

  unregisterFcmToken: async (
    userId: string,
    options: { fcmToken?: string; deviceId?: string } = {},
  ) => {
    await chatNotificationService.unregisterDeviceToken(userId, {
      token: options.fcmToken,
      deviceId: options.deviceId,
    });
    return null;
  },

  updateProfile: async (userId: string, data: UpdateProfileInput) => {
    const current = await prisma.user.findUnique({
      where: { id: userId },
      select: { deletedAt: true },
    });
    if (!current || current.deletedAt) throw new Error('User not found.');

    const normalizedPhone = normalizePhone(data.phone);
    const phoneTaken = await prisma.user.findFirst({
      where: {
        phone: { in: phoneLookupVariants(normalizedPhone) },
        id: { not: userId },
        deletedAt: null,
      },
    });
    if (phoneTaken) throw new Error('Phone number already in use.');

    const email = data.email?.trim() || null;
    if (email) {
      const emailTaken = await prisma.user.findFirst({
        where: { email, id: { not: userId }, deletedAt: null },
      });
      if (emailTaken) throw new Error('Email already in use.');
    }

    const updated = await prisma.user.update({
      where: { id: userId },
      data: {
        fullName: data.fullName,
        phone: normalizedPhone,
        email,
        ...(data.avatarUrl ? { avatarUrl: data.avatarUrl } : {}),
      },
      select: {
        id: true,
        fullName: true,
        phone: true,
        email: true,
        role: true,
        avatarUrl: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    if (data.avatarUrl) {
      await prisma.doctorProfile.updateMany({
        where: { userId },
        data: { avatarUrl: data.avatarUrl },
      });
    }

    return updated;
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

    let user = await prisma.user.findFirst({
      where: { email, deletedAt: null },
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
      user: withDisplayAvatars({
        ...safeUser,
        avatarUrl: sanitizeUploadedAvatarUrl(safeUser.avatarUrl),
      }),
      token,
      refreshToken,
      isNewUser,
    };
  },

  deleteAccount: async (
    userId: string,
    data: { confirm: true; password?: string },
    accessToken?: string,
    refreshToken?: string,
  ) => {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      include: {
        doctorProfile: { select: { id: true } },
      },
    });

    if (!user || user.deletedAt) {
      throw new Error('User not found.');
    }

    const hasEmailLogin =
      user.email != null &&
      user.email.trim().length > 0 &&
      !user.phone.startsWith('google_');

    if (hasEmailLogin) {
      if (!data.password) {
        throw new Error('Password is required to delete your account.');
      }
      const validPassword = await comparePassword(data.password, user.password);
      if (!validPassword) {
        throw new Error('Incorrect password.');
      }
    }

    const activeAppointments = await prisma.appointment.count({
      where: {
        patientId: userId,
        status: { in: ['PENDING', 'APPROVED'] },
        scheduledAt: { gt: new Date() },
      },
    });

    if (activeAppointments > 0) {
      throw new Error(
        'Cancel your upcoming appointments before deleting your account.',
      );
    }

    await prisma.$transaction(async (tx) => {
      await tx.appointment.updateMany({
        where: {
          patientId: userId,
          status: { in: ['PENDING', 'APPROVED'] },
        },
        data: { status: 'CANCELLED' },
      });

      if (user.doctorProfile) {
        await tx.availability.updateMany({
          where: { doctorId: user.doctorProfile.id },
          data: { isActive: false },
        });
        await tx.doctorProfile.update({
          where: { id: user.doctorProfile.id },
          data: {
            bio: null,
            avatarUrl: null,
          },
        });
      }

      await tx.patientHealthProfile.deleteMany({ where: { userId } });
      await tx.slotWaitlist.deleteMany({ where: { patientId: userId } });
      await tx.notification.deleteMany({ where: { userId } });
      await tx.deviceToken.deleteMany({ where: { userId } });

      const anonymizedPassword = await hashPassword(
        crypto.randomBytes(32).toString('hex'),
      );

      await tx.user.update({
        where: { id: userId },
        data: {
          deletedAt: new Date(),
          fullName: 'Deleted User',
          phone: `deleted_${userId}`,
          email: `deleted_${userId}@deleted.local`,
          password: anonymizedPassword,
          fcmToken: null,
          lastToken: null,
        },
      });
    });

    await revokeUserSessions(userId, accessToken, refreshToken, true);

    return { message: 'Account deleted successfully.' };
  },
};
