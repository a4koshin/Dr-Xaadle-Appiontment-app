import "dotenv/config";
import { defineConfig } from "prisma/config";

export default defineConfig({
  schema: "prisma",
  migrations: {
    path: "prisma/migrations",
  },
  datasource: {
    // Use direct (non-pooled) URL for migrations when set; Neon requires this.
    url: process.env["DIRECT_URL"] ?? process.env["DATABASE_URL"],
  },
});
