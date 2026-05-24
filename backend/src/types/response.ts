import { Response } from "express";

export interface ApiResponse<T = unknown> {
  success: boolean;
  message: string;
  data?: T;
  errors?: unknown;
}

export function ok<T>(
  res: Response,
  message: string,
  data?: T,
  status = 200,
): Response {
  const body: ApiResponse<T> = {
    success: true,
    message,
    ...(data !== undefined && { data }),
  };
  return res.status(status).json(body);
}

export function created<T>(res: Response, message: string, data?: T): Response {
  return ok(res, message, data, 201);
}

export function fail(
  res: Response,
  message: string,
  status = 400,
  errors?: unknown,
): Response {
  const body: ApiResponse = {
    success: false,
    message,
  };

  if (errors !== undefined) {
    (body as any).errors = errors;
  }

  return res.status(status).json(body);
}

export function unauthorized(
  res: Response,
  message = "Unauthorized",
): Response {
  return fail(res, message, 401);
}

export function forbidden(res: Response, message = "Forbidden"): Response {
  return fail(res, message, 403);
}

export function notFound(res: Response, message = "Not found"): Response {
  return fail(res, message, 404);
}

export function serverError(
  res: Response,
  message = "Internal server error",
): Response {
  return fail(res, message, 500);
}
