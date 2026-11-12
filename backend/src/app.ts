import express from "express";
import cors from "cors";
import helmet from "helmet";
import routes from "./routes";
import { globalRateLimit } from "./middlewares/rateLimitMiddleware";
import { errorMiddleware } from "./middlewares/errorMiddleware";
import { sanitizeMiddleware } from "./middlewares/sanitizeMiddleware";
import morgan from "morgan";

const app = express();

// Security
app.disable("x-powered-by");
// morgan
app.use(morgan("combined"));

app.use(helmet());
app.use(
  cors({
    origin: ["http://localhost:3000", "http://localhost:4000"],
    methods: ["GET", "POST", "PATCH", "PUT", "DELETE"],
    allowedHeaders: [
      "Content-Type",
      "Authorization",
      "X-Webhook-Timestamp",
      "X-Webhook-Event-Id",
      "X-Webhook-Signature",
      "X-Webhook-Signature-Alg",
      "X-Trace-ID",
    ],
  }),
);

// Capture raw body for Waafi HMAC verification (must use raw bytes, not re-serialized JSON).
app.use(
  express.json({
    verify: (req, _res, buf) => {
      if (req.url?.includes("/payments/webhook")) {
        (req as express.Request).rawBody = Buffer.from(buf);
      }
    },
  }),
);
app.use(express.urlencoded({ extended: true }));

// Sanitize (webhook path skipped — signature depends on exact payload)
app.use(sanitizeMiddleware);

// Rate limit
app.use(globalRateLimit);

// Health check
app.get("/", (_req, res) => {
  res.status(200).json({
    success: true,
    message: "Doctor Booking API is running",
  });
});

// Routes
app.use("/api", routes);

// 404 handler
app.use((_req, res) => {
  res.status(404).json({
    success: false,
    message: "Route not found",
  });
});

// Error handler — must be last
app.use(errorMiddleware);

export default app;
