import cors from "cors";
import express from "express";
import rateLimit from "express-rate-limit";
import helmet from "helmet";
import swaggerUi from "swagger-ui-express";
import { env } from "./config/env";
import { adminKycRouter } from "./routes/adminKycRoutes";
import { adminRouter } from "./routes/adminRoutes";
import { authRouter } from "./routes/authRoutes";
import { electionRouter } from "./routes/electionRoutes";
import { kycRouter } from "./routes/kycRoutes";
import { openApiSpec, systemRouter } from "./routes/systemRoutes";
import { trusteeRouter } from "./routes/trusteeRoutes";
import { store } from "./store/dataStore";
import { logger } from "./utils/logger";

export function createApp() {
  const app = express();

  app.use(helmet());
  const allowedOrigins = [
    ...env.corsOrigins,
    ...(env.frontendUrl ? [env.frontendUrl] : []),
  ];

  app.use(
    cors({
      origin: (origin, callback) => {
        if (!origin || allowedOrigins.includes("*")) {
          callback(null, true);
          return;
        }
        if (
          allowedOrigins.includes(origin) ||
          origin.endsWith(".vercel.app") ||
          origin.startsWith("http://localhost:") ||
          origin.startsWith("http://127.0.0.1:")
        ) {
          callback(null, true);
          return;
        }
        callback(null, false);
      },
      methods: ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
      credentials: true,
    })
  );
  app.use(express.json({ limit: "15mb" }));

  // Auto-persist every successful write operation atomically to disk
  app.use((req, res, next) => {
    if (["POST", "PUT", "PATCH", "DELETE"].includes(req.method)) {
      res.on("finish", () => {
        if (res.statusCode >= 200 && res.statusCode < 400) {
          store.saveToDisk();
        }
      });
    }
    next();
  });

  // Rate limiting (disabled only during automated unit tests for rapid assertions)
  if (process.env.NODE_ENV !== "test") {
    app.use(
      "/api/",
      rateLimit({
        windowMs: 15 * 60 * 1000,
        max: 400,
        standardHeaders: true,
        legacyHeaders: false,
        message: { error: "RATE_LIMITED", message: "Too many requests; please slow down." },
      })
    );
    app.use(
      "/api/v1/auth/login",
      rateLimit({
        windowMs: 15 * 60 * 1000,
        max: 25,
        message: { error: "AUTH_RATE_LIMITED", message: "Too many login attempts." },
      })
    );
  }

  // Root Health Endpoint (Render / Uptime Probes)
  app.get("/health", (_req, res) => {
    res.json({ status: "ok", service: "VOTEX Civic E-Voting API", timestamp: new Date().toISOString() });
  });

  // OpenAPI Documentation
  app.use("/api/v1/docs", swaggerUi.serve, swaggerUi.setup(openApiSpec));
  app.get("/api/v1/openapi.json", (_req, res) => res.json(openApiSpec));

  // API v1 Routes
  app.use("/api/v1/system", systemRouter);
  app.use("/api/v1/auth", authRouter);
  app.use("/api/v1/kyc", kycRouter);
  app.use("/api/v1/elections", electionRouter);
  app.use("/api/v1/admin/kyc", adminKycRouter);
  app.use("/api/v1/admin", adminRouter);
  app.use("/api/v1/trustee", trusteeRouter);

  // 404 Handler
  app.use((_req, res) => {
    res.status(404).json({ error: "NOT_FOUND", message: "API endpoint not found." });
  });

  // Global Secure Exception Handler (Never leaks stack traces or sensitive fields)
  app.use(
    (
      err: Error,
      _req: express.Request,
      res: express.Response,
      _next: express.NextFunction
    ) => {
      logger.error("Unhandled server error", { message: err.message });
      res.status(500).json({
        error: "INTERNAL_SERVER_ERROR",
        message: "An unexpected error occurred while processing your request.",
      });
    }
  );

  return app;
}
