import { Router } from "express";
import multer from "multer";
import { uploadController } from "../controllers/uploadController";
import { authMiddleware } from "../middlewares/authMiddleware";
import { doctorOnly } from "../middlewares/roleMiddleware";

const storage = multer.memoryStorage();
const upload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 MB
  fileFilter: (_req, file, cb) => {
    if (file.mimetype.startsWith("image/")) return cb(null, true);
    cb(new Error("Only image files are allowed."));
  },
});

const router = Router();

router.post(
  "/avatar",
  authMiddleware,
  doctorOnly("DOCTOR", "PATIENT"),
  upload.single("avatar"),
  uploadController.uploadAvatar,
);

export default router;
