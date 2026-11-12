declare global {
  namespace Express {
    interface Request {
      user?: {
        id: string;
        role: "ADMIN" | "DOCTOR" | "PATIENT";
      };
      /** Raw HTTP body bytes for Waafi webhook HMAC verification. */
      rawBody?: Buffer;
    }
  }
}

export {};
