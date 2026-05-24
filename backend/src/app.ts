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
    allowedHeaders: ["Content-Type", "Authorization"],
  }),
);

// Body parsing
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Sanitize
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
