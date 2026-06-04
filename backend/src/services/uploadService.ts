import { uploadBuffer } from "../lib/cloudinary";

export const uploadService = {
  uploadAvatar: async (fileBuffer: Buffer, mimeType: string): Promise<string> => {
    if (!mimeType.startsWith("image/")) {
      throw new Error("Only image files are allowed.");
    }
    const url = await uploadBuffer(fileBuffer, "drxaadle/avatars");
    return url;
  },
};
