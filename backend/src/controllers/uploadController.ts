import { Request, Response } from "express";
import { uploadService } from "../services/uploadService";

export const uploadController = {
  uploadAvatar: async (req: Request, res: Response) => {
    try {
      if (!req.file) {
        return res.status(400).json({ success: false, message: "No file provided." });
      }

      const url = await uploadService.uploadAvatar(req.file.buffer, req.file.mimetype);

      return res.status(200).json({
        success: true,
        message: "Avatar uploaded.",
        data: { url },
      });
    } catch (error: any) {
      return res.status(400).json({ success: false, message: error.message });
    }
  },
};
