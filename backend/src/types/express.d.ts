declare global {
  namespace Express {
    interface Request {
      user?: {
        id: string;
        role: 'ADMIN' | 'DOCTOR' | 'PATIENT';
      };
    }
  }
}

export {};