import { NextFunction, Request, Response } from "express";
import jwt from "jsonwebtoken";
import { env } from "../config/env";
import { UserRole } from "../models/types";
import { store } from "../store/dataStore";

export interface AuthPayload {
  userId: string;
  role: UserRole;
  email: string;
}

export interface AuthenticatedRequest extends Request {
  user?: AuthPayload;
}

export function signJwt(payload: AuthPayload): string {
  return jwt.sign(payload, env.jwtSecret, {
    expiresIn: env.jwtExpiresIn as jwt.SignOptions["expiresIn"],
  });
}

export function requireAuth(
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction
): void {
  const header = req.headers.authorization;
  if (!header || !header.startsWith("Bearer ")) {
    res.status(401).json({ error: "UNAUTHORIZED", message: "Missing bearer authentication token." });
    return;
  }

  const token = header.slice(7).trim();
  try {
    const decoded = jwt.verify(token, env.jwtSecret) as AuthPayload;
    const dbUser = store.users.get(decoded.userId);
    if (!dbUser) {
      res.status(401).json({ error: "UNAUTHORIZED", message: "User session no longer exists." });
      return;
    }
    if (dbUser.status !== "active") {
      res.status(403).json({
        error: "ACCOUNT_SUSPENDED",
        message: `Account is currently ${dbUser.status}. Contact Election Commission support.`,
      });
      return;
    }
    req.user = {
      userId: dbUser.id,
      role: dbUser.role,
      email: dbUser.email,
    };
    next();
  } catch {
    res.status(401).json({ error: "INVALID_TOKEN", message: "Session token is invalid or expired." });
  }
}

export function requireRole(...allowedRoles: UserRole[]) {
  return (req: AuthenticatedRequest, res: Response, next: NextFunction): void => {
    if (!req.user) {
      res.status(401).json({ error: "UNAUTHORIZED", message: "Authentication required." });
      return;
    }
    if (!allowedRoles.includes(req.user.role)) {
      store.appendAuditLog({
        actorUserId: req.user.userId,
        actorRole: req.user.role,
        action: "UNAUTHORIZED_ROLE_ACCESS_ATTEMPT",
        entityType: "endpoint",
        entityId: req.originalUrl,
        payload: { requiredRoles: allowedRoles },
      });
      res.status(403).json({
        error: "FORBIDDEN_ROLE",
        message: `Access denied. Required role: ${allowedRoles.join(" or ")}.`,
      });
      return;
    }
    next();
  };
}
