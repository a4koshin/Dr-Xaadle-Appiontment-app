import { Request, Response, NextFunction } from 'express';
import xss from 'xss';

const sanitizeValue = (value: unknown): unknown => {
  if (typeof value === 'string') {
    return xss(value.trim());
  }
  if (Array.isArray(value)) {
    return value.map(sanitizeValue);
  }
  if (typeof value === 'object' && value !== null) {
    const sanitized: Record<string, unknown> = {};
    for (const key of Object.keys(value)) {
      sanitized[key] = sanitizeValue((value as Record<string, unknown>)[key]);
    }
    return sanitized;
  }
  return value;
};

export const sanitizeMiddleware = (
  req: Request,
  _res: Response,
  next: NextFunction
) => {
  // Waafi HMAC is over raw bytes — do not mutate webhook JSON.
  if (req.path.includes('/payments/webhook') || req.originalUrl.includes('/payments/webhook')) {
    return next();
  }
  if (req.body) {
    req.body = sanitizeValue(req.body);
  }
  next();
};