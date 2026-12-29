import bcrypt from "bcryptjs";
import { Router } from "express";
import { v4 as uuidv4 } from "uuid";
import { z } from "zod";
import { dispatchOtpEmail, verifyCitizenIdentity } from "../adapters/externalAdapters";
import {
  computeOnchainCnicHash,
  encryptCnic,
  generateOtpCode,
  hashCnicBlindIndex,
  maskCnicLast4,
  normalizeCnic,
  sha256Hex,
} from "../crypto/security";
import { AuthenticatedRequest, requireAuth, signJwt } from "../middleware/auth";
import { blockchainService } from "../services/blockchainService";
import { getEmailEngineStatus, sendTransactionalEmail } from "../services/emailService";
import { renderLoginSecurityAlertEmail } from "../services/emailTemplates";
import { computeNextKycState, ensureKycRecord } from "../services/kycService";
import { store } from "../store/dataStore";

export const authRouter = Router();

const registerVoterSchema = z.object({
  fullName: z.string().min(2).max(120),
  email: z.string().email(),
  password: z.string().min(8).max(128),
  phone: z.string().min(7).max(25),
  cnic: z.string().min(13).max(16),
  age: z.number().int().min(18).max(120),
  constituency: z.string().min(2).max(80).default("NA-01 Federal Capital"),
  address: z.string().min(3).max(250).default("Islamabad, Pakistan"),
  walletAddress: z.string().regex(/^0x[a-fA-F0-9]{40}$/, "Valid Ethereum wallet address required"),
});

const loginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(1),
});

authRouter.post("/register", async (req, res) => {
  try {
    const parsed = registerVoterSchema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
      return;
    }

    const data = parsed.data;
    if (store.findUserByEmail(data.email)) {
      res.status(409).json({ error: "EMAIL_EXISTS", message: "An account with this email already exists." });
      return;
    }

    const normalizedWallet = blockchainService.normalizeWalletAddress(data.walletAddress);
    for (const u of store.users.values()) {
      if (u.walletAddress?.toLowerCase() === normalizedWallet.toLowerCase()) {
        res.status(409).json({ error: "WALLET_ALREADY_BOUND", message: "This wallet address is already registered." });
        return;
      }
    }

    // Check if wallet belongs to an existing candidate
    for (const c of store.candidates.values()) {
      if (c.walletAddress.toLowerCase() === normalizedWallet.toLowerCase()) {
        res.status(409).json({
          error: "CANDIDATE_CONFLICT",
          message: "Candidate wallets cannot register as voters.",
        });
        return;
      }
    }

    let normalizedCnic: string;
    try {
      normalizedCnic = normalizeCnic(data.cnic);
    } catch (err) {
      res.status(400).json({ error: "INVALID_CNIC", message: (err as Error).message });
      return;
    }

    const cnicBlindIndex = hashCnicBlindIndex(normalizedCnic);
    if (store.findVoterProfileByCnicBlindIndex(cnicBlindIndex)) {
      res.status(409).json({
        error: "DUPLICATE_CNIC",
        message: "A voter with this CNIC is already registered (one-person-one-vote enforced).",
      });
      return;
    }

    // Run NADRA identity verification adapter (LIVE or SANDBOX_MOCK)
    const nadra = await verifyCitizenIdentity({
      normalizedCnic,
      fullName: data.fullName,
      age: data.age,
    });
    if (!nadra.verified) {
      res.status(422).json({
        error: "IDENTITY_VERIFICATION_FAILED",
        message: nadra.message,
        adapter: nadra.adapter,
      });
      return;
    }

    const now = new Date().toISOString();
    const userId = uuidv4();
    const passwordHash = await bcrypt.hash(data.password, 10);

    const user = {
      id: userId,
      email: data.email.trim().toLowerCase(),
      passwordHash,
      fullName: data.fullName.trim(),
      phone: data.phone.trim(),
      role: "voter" as const,
      status: "active" as const,
      emailVerified: false,
      walletAddress: normalizedWallet,
      createdAt: now,
      updatedAt: now,
    };
    store.users.set(userId, user);

    const profileId = uuidv4();
    const profile = {
      id: profileId,
      userId,
      cnicBlindIndex,
      cnicEncrypted: encryptCnic(normalizedCnic),
      cnicMasked: maskCnicLast4(normalizedCnic),
      onchainCnicHash: computeOnchainCnicHash(normalizedCnic),
      age: data.age,
      constituency: data.constituency,
      address: data.address,
      walletAddress: normalizedWallet,
      verificationStatus: "pending" as const,
      nadraAdapter: nadra.adapter,
      nadraReferenceId: nadra.referenceId,
      evtTokenBalance: "0",
      onchainRegistered: false,
      onchainVerified: false,
      createdAt: now,
      updatedAt: now,
    };
    store.voterProfiles.set(profileId, profile);

    const requestId = uuidv4();
    store.registrationRequests.set(requestId, {
      id: requestId,
      voterProfileId: profileId,
      userId,
      status: "pending",
      submittedAt: now,
      nadraReferenceId: nadra.referenceId,
    });

    // Initialize Multi-Layer KYC State Machine cleanly (NEVER marks official_verified on registration alone)
    const kycRec = ensureKycRecord(userId);
    kycRec.voterProfileId = profileId;
    kycRec.cnicFormatValid = true;
    kycRec.cnicStatus = "format_validated";
    kycRec.state = "MOBILE_PENDING";

    // Generate 6-digit OTP for email verification (10-minute expiry, SHA-256 hashed)
    const otpCode = generateOtpCode();
    store.otpVerifications.unshift({
      id: uuidv4(),
      userId,
      email: user.email,
      purpose: "email_verify",
      codeHash: sha256Hex(otpCode),
      expiresAt: new Date(Date.now() + 10 * 60_000).toISOString(),
      createdAt: now,
    });
    const emailDispatch = await dispatchOtpEmail({
      toEmail: user.email,
      recipientName: user.fullName,
      purpose: "email_verify",
      otpCode,
    });

    store.pushNotification(
      userId,
      "registration",
      "Voter Registration Submitted",
      "Your identity passed NADRA pre-check and is awaiting Election Commission approval.",
      { requestId }
    );

    store.appendAuditLog({
      actorUserId: userId,
      actorRole: "voter",
      action: "VOTER_REGISTERED",
      entityType: "voter_profile",
      entityId: profileId,
      payload: { cnicMasked: profile.cnicMasked, nadraAdapter: nadra.adapter },
    });

    const token = signJwt({ userId: user.id, role: user.role, email: user.email });
    res.status(201).json({
      token,
      user: sanitizeUser(user, profile),
      verification: {
        nadraAdapter: nadra.adapter,
        nadraReferenceId: nadra.referenceId,
        emailMode: emailDispatch.mode,
        emailDispatched: emailDispatch.dispatched,
        emailProviderConfigured: emailDispatch.providerConfigured,
        resendCooldownSeconds: 60,
        expiresInSeconds: 600,
        // NEVER exposed in production — only in non-production sandbox when email provider is unconfigured
        ...(process.env.NODE_ENV !== "production" && !emailDispatch.providerConfigured
          ? { sandboxOtpPreview: otpCode }
          : {}),
      },
    });
  } catch (err) {
    res.status(500).json({ error: "REGISTRATION_ERROR", message: (err as Error).message });
  }
});

authRouter.post("/login", async (req, res) => {
  const parsed = loginSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const user = store.findUserByEmail(parsed.data.email);
  if (!user) {
    store.appendAuditLog({
      actorRole: "anonymous",
      action: "FAILED_LOGIN_UNKNOWN_EMAIL",
      entityType: "auth",
      payload: { emailDomain: parsed.data.email.split("@")[1] || "unknown" },
    });
    res.status(401).json({ error: "INVALID_CREDENTIALS", message: "Invalid email or password." });
    return;
  }

  if (user.status !== "active") {
    res.status(403).json({
      error: "ACCOUNT_SUSPENDED",
      message: `Account is ${user.status}. Please contact Election Commission support.`,
    });
    return;
  }

  const ok = await bcrypt.compare(parsed.data.password, user.passwordHash);
  if (!ok) {
    store.appendAuditLog({
      actorUserId: user.id,
      actorRole: user.role,
      action: "FAILED_LOGIN_BAD_PASSWORD",
      entityType: "auth",
      entityId: user.id,
    });
    res.status(401).json({ error: "INVALID_CREDENTIALS", message: "Invalid email or password." });
    return;
  }

  user.lastLoginAt = new Date().toISOString();
  const profile = store.findVoterProfileByUserId(user.id);
  const trustee = store.findTrusteeByUserId(user.id);
  const token = signJwt({ userId: user.id, role: user.role, email: user.email });

  store.appendAuditLog({
    actorUserId: user.id,
    actorRole: user.role,
    action: "USER_LOGIN_SUCCESS",
    entityType: "auth",
    entityId: user.id,
  });

  // Dispatch non-blocking Login Security Alert when a real email provider (Resend/Gmail) is configured
  if (getEmailEngineStatus().configured && process.env.NODE_ENV !== "test") {
    void sendTransactionalEmail({
      to: user.email,
      purpose: "login_security_alert",
      email: renderLoginSecurityAlertEmail({
        recipientName: user.fullName,
        timestampIso: user.lastLoginAt,
        ipOrContext: String(req.headers["user-agent"] || "VOTEX Client").slice(0, 80),
      }),
    });
  }

  res.json({
    token,
    user: sanitizeUser(user, profile, trustee),
  });
});

// Resend Email Verification OTP with 60-second cooldown & hourly abuse protection
authRouter.post("/resend-otp", requireAuth, async (req: AuthenticatedRequest, res) => {
  const userId = req.user!.userId;
  const user = store.users.get(userId)!;
  if (user.emailVerified) {
    res.json({ alreadyVerified: true, message: "Your email address is already verified." });
    return;
  }

  const nowMs = Date.now();
  const latest = store.otpVerifications.find(
    (o) => o.userId === userId && o.purpose === "email_verify"
  );
  if (latest) {
    const elapsedMs = nowMs - new Date(latest.createdAt).getTime();
    if (elapsedMs < 60_000) {
      const waitSec = Math.ceil((60_000 - elapsedMs) / 1000);
      res.status(429).json({
        error: "OTP_RESEND_COOLDOWN",
        message: `Please wait ${waitSec} seconds before requesting another verification code.`,
        retryAfterSeconds: waitSec,
      });
      return;
    }
  }

  const oneHourAgo = nowMs - 3600_000;
  const recentCount = store.otpVerifications.filter(
    (o) =>
      o.userId === userId &&
      o.purpose === "email_verify" &&
      new Date(o.createdAt).getTime() > oneHourAgo
  ).length;
  if (recentCount >= 6) {
    res.status(429).json({
      error: "OTP_RATE_LIMITED",
      message: "Maximum hourly email OTP requests reached. Please try again later.",
    });
    return;
  }

  const nowIso = new Date(nowMs).toISOString();
  // Invalidate prior unconsumed verification OTPs
  for (const prev of store.otpVerifications) {
    if (prev.userId === userId && prev.purpose === "email_verify" && !prev.consumedAt) {
      prev.consumedAt = nowIso;
    }
  }

  const otpCode = generateOtpCode();
  const dispatch = await dispatchOtpEmail({
    toEmail: user.email,
    recipientName: user.fullName,
    purpose: "email_verify",
    otpCode,
  });

  if (!dispatch.dispatched) {
    res.status(503).json({
      error: dispatch.providerConfigured ? "EMAIL_PROVIDER_ERROR" : "EMAIL_PROVIDER_UNCONFIGURED",
      message:
        dispatch.errorReason ||
        "Unable to send verification email right now. Please contact support.",
      provider: dispatch.mode,
    });
    return;
  }

  store.otpVerifications.unshift({
    id: uuidv4(),
    userId,
    email: user.email,
    purpose: "email_verify",
    codeHash: sha256Hex(otpCode),
    expiresAt: new Date(nowMs + 10 * 60_000).toISOString(),
    createdAt: nowIso,
  });

  res.json({
    sent: true,
    emailMode: dispatch.mode,
    providerConfigured: dispatch.providerConfigured,
    resendCooldownSeconds: 60,
    expiresInSeconds: 600,
    ...(process.env.NODE_ENV !== "production" && !dispatch.providerConfigured
      ? { sandboxOtpPreview: otpCode }
      : {}),
  });
});

authRouter.post("/verify-otp", requireAuth, (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    code: z.string().regex(/^\d{6}$/, "6-digit numeric verification code required"),
    purpose: z.enum(["email_verify", "login_2fa"]).default("email_verify"),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", message: "Enter a valid 6-digit code." });
    return;
  }

  const user = store.users.get(req.user!.userId)!;
  const codeHash = sha256Hex(parsed.data.code);
  const now = Date.now();

  const latestForPurpose = store.otpVerifications.find(
    (o) => o.userId === user.id && o.purpose === parsed.data.purpose
  );

  if (!latestForPurpose) {
    res.status(400).json({ error: "OTP_NOT_FOUND", message: "No verification code found. Please request a new code." });
    return;
  }

  if (latestForPurpose.consumedAt && latestForPurpose.codeHash === codeHash) {
    res.status(400).json({
      error: "OTP_ALREADY_USED",
      message: "This verification code has already been used. Request a new code if needed.",
    });
    return;
  }

  const match = store.otpVerifications.find(
    (o) =>
      o.userId === user.id &&
      o.purpose === parsed.data.purpose &&
      !o.consumedAt &&
      o.codeHash === codeHash
  );

  if (!match) {
    res.status(400).json({ error: "INVALID_OTP", message: "Incorrect verification code. Please check your email and try again." });
    return;
  }

  if (new Date(match.expiresAt).getTime() <= now) {
    res.status(400).json({ error: "OTP_EXPIRED", message: "Verification code has expired. Tap Resend Code to get a fresh one." });
    return;
  }

  const nowIso = new Date(now).toISOString();
  match.consumedAt = nowIso;
  if (parsed.data.purpose === "email_verify") {
    user.emailVerified = true;
    user.updatedAt = nowIso;
    const kyc = ensureKycRecord(user.id);
    kyc.emailStatus = "verified";
    kyc.emailVerifiedAt = nowIso;
    kyc.state = computeNextKycState(kyc);
    kyc.updatedAt = nowIso;
  }

  res.json({ verified: true, emailVerified: user.emailVerified });
});

authRouter.post("/forgot-password", async (req, res) => {
  const schema = z.object({ email: z.string().email() });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const user = store.findUserByEmail(parsed.data.email);
  let preview: string | undefined;
  if (user) {
    const otpCode = generateOtpCode();
    store.otpVerifications.push({
      id: uuidv4(),
      userId: user.id,
      email: user.email,
      purpose: "password_reset",
      codeHash: sha256Hex(otpCode),
      expiresAt: new Date(Date.now() + 15 * 60_000).toISOString(),
      createdAt: new Date().toISOString(),
    });
    await dispatchOtpEmail({
      toEmail: user.email,
      recipientName: user.fullName,
      purpose: "password_reset",
      otpCode,
    });
    if (process.env.NODE_ENV !== "production") preview = otpCode;
  }

  // Always return generic success to prevent account enumeration
  res.json({
    message: "If an account exists for that email, a 6-digit password reset OTP has been dispatched.",
    ...(preview ? { sandboxOtpPreview: preview } : {}),
  });
});

authRouter.post("/reset-password", async (req, res) => {
  const schema = z.object({
    email: z.string().email(),
    otpCode: z.string().length(6),
    newPassword: z.string().min(8).max(128),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const user = store.findUserByEmail(parsed.data.email);
  if (!user) {
    res.status(400).json({ error: "INVALID_RESET", message: "Invalid or expired reset request." });
    return;
  }

  const codeHash = sha256Hex(parsed.data.otpCode);
  const match = store.otpVerifications.find(
    (o) =>
      o.userId === user.id &&
      o.purpose === "password_reset" &&
      !o.consumedAt &&
      o.codeHash === codeHash &&
      new Date(o.expiresAt).getTime() > Date.now()
  );

  if (!match) {
    res.status(400).json({ error: "INVALID_OR_EXPIRED_OTP", message: "Invalid or expired reset OTP." });
    return;
  }

  match.consumedAt = new Date().toISOString();
  user.passwordHash = await bcrypt.hash(parsed.data.newPassword, 10);
  user.updatedAt = new Date().toISOString();

  store.appendAuditLog({
    actorUserId: user.id,
    actorRole: user.role,
    action: "PASSWORD_RESET_COMPLETED",
    entityType: "auth",
    entityId: user.id,
  });

  res.json({ message: "Password updated successfully. You may now sign in." });
});

authRouter.get("/me", requireAuth, (req: AuthenticatedRequest, res) => {
  const user = store.users.get(req.user!.userId)!;
  const profile = store.findVoterProfileByUserId(user.id);
  const trustee = store.findTrusteeByUserId(user.id);
  res.json({ user: sanitizeUser(user, profile, trustee) });
});

authRouter.put("/profile", requireAuth, (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    fullName: z.string().min(2).max(120).optional(),
    phone: z.string().min(7).max(25).optional(),
    address: z.string().min(3).max(250).optional(),
    walletAddress: z
      .string()
      .regex(/^0x[a-fA-F0-9]{40}$/)
      .optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const user = store.users.get(req.user!.userId)!;
  if (parsed.data.fullName) user.fullName = parsed.data.fullName.trim();
  if (parsed.data.phone) user.phone = parsed.data.phone.trim();
  if (parsed.data.walletAddress) {
    const normalized = blockchainService.normalizeWalletAddress(parsed.data.walletAddress);
    user.walletAddress = normalized;
    const vp = store.findVoterProfileByUserId(user.id);
    if (vp) vp.walletAddress = normalized;
  }
  const profile = store.findVoterProfileByUserId(user.id);
  if (profile && parsed.data.address) {
    profile.address = parsed.data.address.trim();
  }
  user.updatedAt = new Date().toISOString();

  res.json({ user: sanitizeUser(user, profile, store.findTrusteeByUserId(user.id)) });
});

authRouter.post("/fcm-token", requireAuth, (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    deviceToken: z.string().min(10),
    platform: z.enum(["android", "ios", "web"]).default("android"),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }
  store.fcmTokens.set(parsed.data.deviceToken, {
    userId: req.user!.userId,
    platform: parsed.data.platform,
  });
  res.json({ registered: true });
});

authRouter.post("/logout", requireAuth, (req: AuthenticatedRequest, res) => {
  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: req.user!.role,
    action: "USER_LOGOUT",
    entityType: "auth",
    entityId: req.user!.userId,
  });
  res.json({ loggedOut: true });
});

export function sanitizeUser(
  user: import("../models/types").User,
  profile?: import("../models/types").VoterProfile,
  trustee?: import("../models/types").TrusteeAccount
) {
  return {
    id: user.id,
    email: user.email,
    fullName: user.fullName,
    phone: user.phone,
    role: user.role,
    status: user.status,
    emailVerified: user.emailVerified,
    walletAddress: user.walletAddress,
    avatarUrl: user.avatarUrl,
    lastLoginAt: user.lastLoginAt,
    createdAt: user.createdAt,
    voterProfile: profile
      ? {
          id: profile.id,
          cnicMasked: profile.cnicMasked,
          age: profile.age,
          constituency: profile.constituency,
          address: profile.address,
          walletAddress: profile.walletAddress,
          verificationStatus: profile.verificationStatus,
          nadraAdapter: profile.nadraAdapter,
          nadraReferenceId: profile.nadraReferenceId,
          evtTokenBalance: profile.evtTokenBalance,
          onchainVerified: profile.onchainVerified,
        }
      : null,
    trusteeProfile: trustee
      ? {
          id: trustee.id,
          trusteeSlot: trustee.trusteeSlot,
          walletAddress: trustee.walletAddress,
          publicKeyHex: trustee.publicKeyHex,
          isActive: trustee.isActive,
        }
      : null,
  };
}
