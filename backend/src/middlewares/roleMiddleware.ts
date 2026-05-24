import { Request, Response, NextFunction } from "express";

export const doctorOnly = (...roles: Array<"ADMIN" | "DOCTOR" | "PATIENT">) => {
  return (req: Request, res: Response, next: NextFunction) => {
    if (!req.user) {
      return res.status(401).json({
        success: false,
        message: "Unauthorized.",
      });
    }

    if (!roles.includes(req.user.role as any)) {
      return res.status(403).json({
        success: false,
        message: "Forbidden. You do not have permission.",
      });
    }

    next();
  };
};
