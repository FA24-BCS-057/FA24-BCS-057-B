import { Router } from "express";
import { v4 as uuidv4 } from "uuid";
import { z } from "zod";
import {
  dispatchKycEmailOtp,
  dispatchSmsOtp,
  getKycProviderConfigurationStatus,
  runLiveFaceAndLivenessVerification,
  verifyOfficialCnicIdentity,
} from "../adapters/kycProviderAdapters";
import { env } from "../config/env";
import {
  generateOtpCode,
  generateSecureToken,
  normalizeCnic,
  sha256Hex,
} from "../crypto/security";
import { AuthenticatedRequest, requireAuth } from "../middleware/auth";
import {
  computeNextKycState,
  decryptDocumentBytes,
  ensureKycRecord,
  hashMobileBlindIndex,
  maskPhoneNumber,
  normalizePhoneE164,
  recordKycAttempt,
  serializeVoterKycSummary,
  signDocumentAccessToken,
  storePrivateKycDocument,
  verifyDocumentAccessToken,
} from "../services/kycService";
import { store } from "../store/dataStore";

export const kycRouter = Router();

const OTP_TTL_MS = 10 * 60_000; // 10 minutes
const OTP_RESEND_COOLDOWN_MS = 60_000; // 60 seconds
const OTP_MAX_ATTEMPTS = 5;
const OTP_LOCKOUT_MS = 15 * 60_000; // 15 minutes brute-force lockout

// ============================================================================
// 1. GET /api/v1/kyc/status — Applicant Verification Center State
// ============================================================================
kycRouter.get("/status", requireAuth, (req: AuthenticatedRequest, res) => {
  const rec = ensureKycRecord(req.user!.userId);
  res.json({
    kyc: serializeVoterKycSummary(rec),
    providers: getKycProviderConfigurationStatus(),
  });
});

// ============================================================================
// 2. POST /api/v1/kyc/consent — Mandatory Biometric & Identity Data Consent
// ============================================================================
kycRouter.post("/consent", requireAuth, (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    accepted: z.literal(true),
    consentVersion: z.string().min(2).max(40).default("v1.0-2026"),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({
      error: "CONSENT_REQUIRED",
      message: "Explicit biometric and identity processing consent must be accepted.",
    });
    return;
  }

  const rec = ensureKycRecord(req.user!.userId);
  const now = new Date().toISOString();
  rec.consentAccepted = true;
  rec.consentVersion = parsed.data.consentVersion;
  rec.consentAcceptedAt = now;
  rec.retentionExpiresAt = new Date(Date.now() + env.kycDocRetentionDays * 86400_000).toISOString();
  rec.updatedAt = now;

  recordKycAttempt({
    userId: req.user!.userId,
    kycId: rec.id,
    factor: "consent",
    outcome: "passed",
    providerName: "VOTEX_CONSENT_LEDGER",
  });

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: req.user!.role,
    action: "KYC_CONSENT_ACCEPTED",
    entityType: "kyc_verification",
    entityId: rec.id,
    payload: { consentVersion: rec.consentVersion },
  });

  res.json({ kyc: serializeVoterKycSummary(rec) });
});

// ============================================================================
// 3. MOBILE NUMBER OTP VERIFICATION (SMS Provider + Cooldown + Duplicate Block)
// ============================================================================
kycRouter.post("/mobile/send-otp", requireAuth, async (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    phone: z.string().min(7).max(25),
    purpose: z.enum(["mobile_verify", "reverify"]).default("mobile_verify"),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  let phoneE164: string;
  try {
    phoneE164 = normalizePhoneE164(parsed.data.phone);
  } catch (err) {
    res.status(400).json({ error: "INVALID_PHONE_FORMAT", message: (err as Error).message });
    return;
  }

  const userId = req.user!.userId;
  const mobileBlindIndex = hashMobileBlindIndex(phoneE164);

  // Prevent duplicate accounts using the same verified mobile number
  for (const other of store.kycVerifications.values()) {
    if (
      other.userId !== userId &&
      other.mobileStatus === "verified" &&
      other.mobileE164BlindIndex === mobileBlindIndex
    ) {
      res.status(409).json({
        error: "DUPLICATE_VERIFIED_MOBILE",
        message: "This mobile number is already verified on another VOTEX account.",
      });
      return;
    }
  }

  // Enforce 60-second resend cooldown
  const nowMs = Date.now();
  const latest = store.kycOtpChallenges.find(
    (c) => c.userId === userId && c.channel === "sms" && !c.consumedAt
  );
  if (latest && new Date(latest.resendAvailableAt).getTime() > nowMs) {
    const waitSec = Math.ceil((new Date(latest.resendAvailableAt).getTime() - nowMs) / 1000);
    res.status(429).json({
      error: "OTP_RESEND_COOLDOWN",
      message: `Please wait ${waitSec} seconds before requesting another SMS OTP.`,
      retryAfterSeconds: waitSec,
    });
    return;
  }

  // Enforce hourly abuse cap (max 6 SMS OTPs per hour per account)
  const oneHourAgo = nowMs - 3600_000;
  const recentCount = store.kycOtpChallenges.filter(
    (c) => c.userId === userId && c.channel === "sms" && new Date(c.createdAt).getTime() > oneHourAgo
  ).length;
  if (recentCount >= 6) {
    res.status(429).json({
      error: "OTP_RATE_LIMITED",
      message: "Maximum hourly SMS OTP limit reached. Please try again later.",
    });
    return;
  }

  const rec = ensureKycRecord(userId);
  const otpCode = generateOtpCode();
  const dispatch = await dispatchSmsOtp({
    phoneE164,
    otpCode,
    purpose: parsed.data.purpose,
  });

  if (!dispatch.dispatched) {
    recordKycAttempt({
      userId,
      kycId: rec.id,
      factor: "mobile",
      outcome: dispatch.providerConfigured ? "failed" : "provider_unconfigured",
      providerName: dispatch.provider,
      failureReason: dispatch.errorReason,
    });
    res.status(503).json({
      error: dispatch.providerConfigured ? "SMS_PROVIDER_ERROR" : "SMS_PROVIDER_UNCONFIGURED",
      message: dispatch.errorReason || "Unable to send SMS OTP at this time.",
      provider: dispatch.provider,
    });
    return;
  }

  // Invalidate any previous unconsumed SMS challenges for this user
  const nowIso = new Date(nowMs).toISOString();
  for (const prev of store.kycOtpChallenges) {
    if (prev.userId === userId && prev.channel === "sms" && !prev.consumedAt) {
      prev.consumedAt = nowIso;
    }
  }

  const masked = maskPhoneNumber(phoneE164);
  const challengeId = uuidv4();
  store.kycOtpChallenges.unshift({
    id: challengeId,
    userId,
    channel: "sms",
    targetMasked: masked,
    targetHash: mobileBlindIndex,
    targetRawDomainOrSuffix: phoneE164.slice(-4),
    purpose: parsed.data.purpose,
    codeHash: sha256Hex(`sms:${userId}:${otpCode}`),
    attempts: 0,
    maxAttempts: OTP_MAX_ATTEMPTS,
    resendAvailableAt: new Date(nowMs + OTP_RESEND_COOLDOWN_MS).toISOString(),
    expiresAt: new Date(nowMs + OTP_TTL_MS).toISOString(),
    providerName: dispatch.provider,
    providerMessageId: dispatch.messageId,
    deliveryStatus: "dispatched",
    createdAt: nowIso,
  });

  const user = store.users.get(userId);
  if (user) user.phone = phoneE164;
  rec.mobileMasked = masked;
  rec.mobileProvider = dispatch.provider;
  rec.mobileProviderRef = dispatch.messageId;
  rec.updatedAt = nowIso;

  recordKycAttempt({
    userId,
    kycId: rec.id,
    factor: "mobile",
    outcome: "initiated",
    providerName: dispatch.provider,
    providerReference: dispatch.messageId,
  });

  res.json({
    sent: true,
    challengeId,
    maskedMobile: masked,
    provider: dispatch.provider,
    providerConfigured: dispatch.providerConfigured,
    expiresInSeconds: OTP_TTL_MS / 1000,
    resendCooldownSeconds: OTP_RESEND_COOLDOWN_MS / 1000,
    // NEVER returned in production — only in non-production sandbox when SMS provider is unconfigured
    ...(env.nodeEnv !== "production" && !dispatch.providerConfigured
      ? { sandboxOtpPreview: otpCode }
      : {}),
  });
});

kycRouter.post("/mobile/verify-otp", requireAuth, (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    code: z.string().regex(/^\d{6}$/, "6-digit OTP code required"),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const userId = req.user!.userId;
  const rec = ensureKycRecord(userId);
  const nowMs = Date.now();
  const nowIso = new Date(nowMs).toISOString();

  const latest = store.kycOtpChallenges.find((c) => c.userId === userId && c.channel === "sms");
  if (!latest) {
    res.status(400).json({ error: "OTP_NOT_REQUESTED", message: "Please request an SMS OTP first." });
    return;
  }
  if (latest.consumedAt) {
    res.status(400).json({
      error: "OTP_ALREADY_USED",
      message: "This OTP has already been used. Please request a new code.",
    });
    return;
  }
  if (latest.lockedUntil && new Date(latest.lockedUntil).getTime() > nowMs) {
    res.status(429).json({
      error: "OTP_LOCKED_BRUTE_FORCE",
      message: "Too many incorrect OTP attempts. Please wait 15 minutes before retrying.",
    });
    return;
  }
  if (new Date(latest.expiresAt).getTime() <= nowMs) {
    recordKycAttempt({
      userId,
      kycId: rec.id,
      factor: "mobile",
      outcome: "failed",
      providerName: latest.providerName,
      failureReason: "SMS OTP expired.",
    });
    res.status(400).json({ error: "OTP_EXPIRED", message: "SMS OTP has expired. Request a new code." });
    return;
  }

  const expectedHash = sha256Hex(`sms:${userId}:${parsed.data.code}`);
  if (latest.codeHash !== expectedHash) {
    latest.attempts += 1;
    if (latest.attempts >= latest.maxAttempts) {
      latest.lockedUntil = new Date(nowMs + OTP_LOCKOUT_MS).toISOString();
    }
    recordKycAttempt({
      userId,
      kycId: rec.id,
      factor: "mobile",
      outcome: "failed",
      providerName: latest.providerName,
      failureReason: `Incorrect SMS OTP (attempt ${latest.attempts}/${latest.maxAttempts}).`,
    });
    res.status(latest.attempts >= latest.maxAttempts ? 429 : 400).json({
      error: latest.attempts >= latest.maxAttempts ? "OTP_LOCKED_BRUTE_FORCE" : "INVALID_OTP",
      message:
        latest.attempts >= latest.maxAttempts
          ? "Maximum OTP attempts exceeded. Verification temporarily locked."
          : `Incorrect OTP code. ${latest.maxAttempts - latest.attempts} attempts remaining.`,
      attemptsRemaining: Math.max(0, latest.maxAttempts - latest.attempts),
    });
    return;
  }

  latest.consumedAt = nowIso;
  rec.mobileStatus = "verified";
  rec.mobileE164BlindIndex = latest.targetHash;
  rec.mobileMasked = latest.targetMasked;
  rec.mobileVerifiedAt = nowIso;
  rec.state = computeNextKycState(rec);
  rec.updatedAt = nowIso;

  recordKycAttempt({
    userId,
    kycId: rec.id,
    factor: "mobile",
    outcome: "passed",
    providerName: latest.providerName,
    providerReference: latest.providerMessageId,
  });

  store.pushNotification(
    userId,
    "registration",
    "Mobile Number Verified",
    "Your mobile number has been verified. Continue to the next verification step.",
    { factor: "mobile" }
  );

  store.appendAuditLog({
    actorUserId: userId,
    actorRole: req.user!.role,
    action: "KYC_MOBILE_VERIFIED",
    entityType: "kyc_verification",
    entityId: rec.id,
    payload: { provider: latest.providerName },
  });

  res.json({ verified: true, kyc: serializeVoterKycSummary(rec) });
});

// ============================================================================
// 4. EMAIL OTP & VERIFICATION LINK (Cooldown, Attempt Limits, Email Change)
// ============================================================================
kycRouter.post("/email/send-otp", requireAuth, async (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    email: z.string().email().optional(),
    purpose: z.enum(["email_verify", "email_change", "reverify"]).default("email_verify"),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const userId = req.user!.userId;
  const user = store.users.get(userId)!;
  const targetEmail = (parsed.data.email || user.email).trim().toLowerCase();

  // Duplicate verified email guard when changing email
  for (const other of store.users.values()) {
    if (other.id !== userId && other.email.toLowerCase() === targetEmail && other.emailVerified) {
      res.status(409).json({
        error: "DUPLICATE_VERIFIED_EMAIL",
        message: "This email address is already verified on another account.",
      });
      return;
    }
  }

  const nowMs = Date.now();
  const latest = store.kycOtpChallenges.find(
    (c) => c.userId === userId && c.channel === "email" && !c.consumedAt
  );
  if (latest && new Date(latest.resendAvailableAt).getTime() > nowMs) {
    const waitSec = Math.ceil((new Date(latest.resendAvailableAt).getTime() - nowMs) / 1000);
    res.status(429).json({
      error: "OTP_RESEND_COOLDOWN",
      message: `Please wait ${waitSec} seconds before requesting another email verification code.`,
      retryAfterSeconds: waitSec,
    });
    return;
  }

  const rec = ensureKycRecord(userId);
  const otpCode = generateOtpCode();
  const linkToken = generateSecureToken(24);
  const dispatch = await dispatchKycEmailOtp({
    toEmail: targetEmail,
    otpCode,
    verificationToken: linkToken,
    purpose: parsed.data.purpose,
  });

  if (!dispatch.dispatched) {
    recordKycAttempt({
      userId,
      kycId: rec.id,
      factor: "email",
      outcome: dispatch.providerConfigured ? "failed" : "provider_unconfigured",
      providerName: dispatch.provider,
      failureReason: dispatch.errorReason,
    });
    res.status(503).json({
      error: dispatch.providerConfigured ? "EMAIL_PROVIDER_ERROR" : "EMAIL_PROVIDER_UNCONFIGURED",
      message: dispatch.errorReason || "Unable to send verification email.",
      provider: dispatch.provider,
    });
    return;
  }

  const nowIso = new Date(nowMs).toISOString();
  for (const prev of store.kycOtpChallenges) {
    if (prev.userId === userId && prev.channel === "email" && !prev.consumedAt) {
      prev.consumedAt = nowIso;
    }
  }

  const [localPart, domain] = targetEmail.split("@");
  const maskedEmail = `${localPart.slice(0, 2)}***@${domain}`;

  store.kycOtpChallenges.unshift({
    id: uuidv4(),
    userId,
    channel: "email",
    targetMasked: maskedEmail,
    targetHash: sha256Hex(targetEmail),
    targetRawDomainOrSuffix: domain || "",
    purpose: parsed.data.purpose,
    codeHash: sha256Hex(`email:${userId}:${otpCode}`),
    linkTokenHash: sha256Hex(`email-link:${userId}:${linkToken}`),
    attempts: 0,
    maxAttempts: OTP_MAX_ATTEMPTS,
    resendAvailableAt: new Date(nowMs + OTP_RESEND_COOLDOWN_MS).toISOString(),
    expiresAt: new Date(nowMs + OTP_TTL_MS).toISOString(),
    providerName: dispatch.provider,
    providerMessageId: dispatch.messageId,
    deliveryStatus: "dispatched",
    createdAt: nowIso,
  });

  if (targetEmail !== user.email) {
    user.email = targetEmail;
    user.emailVerified = false;
    rec.emailStatus = "pending";
  }
  rec.emailProvider = dispatch.provider;
  rec.emailProviderRef = dispatch.messageId;
  rec.updatedAt = nowIso;

  recordKycAttempt({
    userId,
    kycId: rec.id,
    factor: "email",
    outcome: "initiated",
    providerName: dispatch.provider,
    providerReference: dispatch.messageId,
  });

  res.json({
    sent: true,
    maskedEmail,
    provider: dispatch.provider,
    providerConfigured: dispatch.providerConfigured,
    expiresInSeconds: OTP_TTL_MS / 1000,
    resendCooldownSeconds: OTP_RESEND_COOLDOWN_MS / 1000,
    ...(env.nodeEnv !== "production" && !dispatch.providerConfigured
      ? { sandboxOtpPreview: otpCode, sandboxLinkTokenPreview: linkToken }
      : {}),
  });
});

kycRouter.post("/email/verify", requireAuth, (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    code: z.string().regex(/^\d{6}$/).optional(),
    token: z.string().min(16).optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success || (!parsed.data.code && !parsed.data.token)) {
    res.status(400).json({
      error: "VALIDATION_ERROR",
      message: "Provide either a 6-digit email OTP code or verification link token.",
    });
    return;
  }

  const userId = req.user!.userId;
  const user = store.users.get(userId)!;
  const rec = ensureKycRecord(userId);
  const nowMs = Date.now();
  const nowIso = new Date(nowMs).toISOString();

  const latest = store.kycOtpChallenges.find((c) => c.userId === userId && c.channel === "email");
  if (!latest) {
    res.status(400).json({ error: "OTP_NOT_REQUESTED", message: "Request an email verification code first." });
    return;
  }
  if (latest.consumedAt) {
    res.status(400).json({ error: "OTP_ALREADY_USED", message: "This verification token has already been used." });
    return;
  }
  if (latest.lockedUntil && new Date(latest.lockedUntil).getTime() > nowMs) {
    res.status(429).json({ error: "OTP_LOCKED_BRUTE_FORCE", message: "Too many failed attempts. Try later." });
    return;
  }
  if (new Date(latest.expiresAt).getTime() <= nowMs) {
    recordKycAttempt({
      userId,
      kycId: rec.id,
      factor: "email",
      outcome: "failed",
      providerName: latest.providerName,
      failureReason: "Email verification OTP/link expired.",
    });
    res.status(400).json({ error: "TOKEN_EXPIRED", message: "Email verification code or link has expired." });
    return;
  }

  const codeMatches =
    parsed.data.code && latest.codeHash === sha256Hex(`email:${userId}:${parsed.data.code}`);
  const tokenMatches =
    parsed.data.token && latest.linkTokenHash === sha256Hex(`email-link:${userId}:${parsed.data.token}`);

  if (!codeMatches && !tokenMatches) {
    latest.attempts += 1;
    if (latest.attempts >= latest.maxAttempts) {
      latest.lockedUntil = new Date(nowMs + OTP_LOCKOUT_MS).toISOString();
    }
    recordKycAttempt({
      userId,
      kycId: rec.id,
      factor: "email",
      outcome: "failed",
      providerName: latest.providerName,
      failureReason: "Invalid email OTP or verification token.",
    });
    res.status(latest.attempts >= latest.maxAttempts ? 429 : 400).json({
      error: "INVALID_EMAIL_TOKEN",
      message: "Invalid email verification code or token.",
    });
    return;
  }

  latest.consumedAt = nowIso;
  user.emailVerified = true;
  user.updatedAt = nowIso;
  rec.emailStatus = "verified";
  rec.emailVerifiedAt = nowIso;
  rec.state = computeNextKycState(rec);
  rec.updatedAt = nowIso;

  recordKycAttempt({
    userId,
    kycId: rec.id,
    factor: "email",
    outcome: "passed",
    providerName: latest.providerName,
    providerReference: latest.providerMessageId,
  });

  store.pushNotification(
    userId,
    "registration",
    "Email Address Verified",
    "Your email address is verified. Proceed to CNIC document submission.",
    { factor: "email" }
  );

  res.json({ verified: true, kyc: serializeVoterKycSummary(rec) });
});

// ============================================================================
// 5. CNIC FORMAT + PRIVATE IDENTITY DOCUMENT SUBMISSION + OFFICIAL ADAPTER
// ============================================================================
kycRouter.post("/cnic/submit", requireAuth, async (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    cnic: z.string().min(1).max(30),
    cnicFrontBase64: z.string().min(16),
    cnicBackBase64: z.string().min(16).optional(),
    additionalDocumentBase64: z.string().min(16).optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const userId = req.user!.userId;
  const user = store.users.get(userId)!;
  const profile = store.findVoterProfileByUserId(userId);
  const rec = ensureKycRecord(userId);

  if (!rec.consentAccepted) {
    res.status(400).json({
      error: "CONSENT_REQUIRED",
      message: "Please accept biometric and identity data processing consent before uploading documents.",
    });
    return;
  }

  let normalizedCnic: string;
  try {
    normalizedCnic = normalizeCnic(parsed.data.cnic);
  } catch (err) {
    recordKycAttempt({
      userId,
      kycId: rec.id,
      factor: "cnic",
      outcome: "failed",
      providerName: "VOTEX_CNIC_FORMAT_VALIDATOR",
      failureReason: (err as Error).message,
    });
    res.status(400).json({ error: "INVALID_CNIC_FORMAT", message: (err as Error).message });
    return;
  }

  // Validate & encrypt private identity images
  let frontDoc;
  let backDoc;
  try {
    frontDoc = storePrivateKycDocument({
      userId,
      kycId: rec.id,
      documentType: "cnic_front",
      base64Image: parsed.data.cnicFrontBase64,
    });
    if (parsed.data.cnicBackBase64) {
      backDoc = storePrivateKycDocument({
        userId,
        kycId: rec.id,
        documentType: "cnic_back",
        base64Image: parsed.data.cnicBackBase64,
      });
    }
    if (parsed.data.additionalDocumentBase64) {
      storePrivateKycDocument({
        userId,
        kycId: rec.id,
        documentType: "additional_document",
        base64Image: parsed.data.additionalDocumentBase64,
      });
    }
  } catch (err) {
    res.status(400).json({ error: "INVALID_DOCUMENT_UPLOAD", message: (err as Error).message });
    return;
  }

  const nowIso = new Date().toISOString();
  rec.cnicFormatValid = true;
  rec.cnicDocumentSubmittedAt = nowIso;
  rec.cnicStatus = "document_submitted";

  // Attempt Official Identity Provider (LIVE_NADRA) if authorized credentials exist;
  // NEVER claims official_verified from format validation or document upload alone!
  const official = await verifyOfficialCnicIdentity({
    normalizedCnic,
    fullName: user.fullName,
    age: profile?.age || 25,
  });

  rec.cnicProvider = official.provider;
  rec.cnicProviderRef = official.providerReference;
  rec.cnicProviderStatus = official.message;
  rec.cnicStatus = official.cnicStatus; // "official_verified" ONLY when LIVE_NADRA confirms, else "manual_review" or "failed"
  if (official.cnicStatus === "official_verified") {
    rec.cnicOfficialVerifiedAt = nowIso;
  }
  rec.additionalDocsRequested = false;
  if (rec.state === "REVERIFICATION_REQUIRED") {
    rec.state = "MANUAL_REVIEW";
  } else {
    rec.state = computeNextKycState(rec);
  }
  rec.updatedAt = nowIso;

  recordKycAttempt({
    userId,
    kycId: rec.id,
    factor: "official_id",
    outcome:
      official.cnicStatus === "official_verified"
        ? "passed"
        : official.timedOut
        ? "timeout"
        : official.providerConfigured
        ? official.cnicStatus === "failed"
          ? "failed"
          : "manual_review"
        : "provider_unconfigured",
    providerName: official.provider,
    providerReference: official.providerReference,
    failureReason: official.cnicStatus === "official_verified" ? undefined : official.message,
  });

  store.appendAuditLog({
    actorUserId: userId,
    actorRole: req.user!.role,
    action: "KYC_CNIC_DOCUMENTS_SUBMITTED",
    entityType: "kyc_verification",
    entityId: rec.id,
    payload: {
      cnicStatus: rec.cnicStatus,
      providerConfigured: official.providerConfigured,
      docsStored: backDoc ? 2 : 1,
    },
  });

  res.json({
    submitted: true,
    cnicStatus: rec.cnicStatus,
    officialProviderConfigured: official.providerConfigured,
    message: official.message,
    frontDocumentId: frontDoc.id,
    backDocumentId: backDoc?.id,
    kyc: serializeVoterKycSummary(rec),
  });
});

// ============================================================================
// 6. LIVE FACIAL VERIFICATION & LIVENESS DETECTION (Provider-Backed Only!)
// ============================================================================
kycRouter.post("/face/verify", requireAuth, async (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    selfieBase64: z.string().min(32),
    captureSource: z.enum(["live_camera", "gallery_rejected"]).default("live_camera"),
    livenessChallengePassedClientSide: z.boolean().default(true),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const userId = req.user!.userId;
  const rec = ensureKycRecord(userId);
  if (!rec.consentAccepted) {
    res.status(400).json({
      error: "CONSENT_REQUIRED",
      message: "Biometric processing consent is required before live facial verification.",
    });
    return;
  }

  // Must have a submitted CNIC front portrait to compare against
  const cnicFront = Array.from(store.kycDocuments.values()).find(
    (d) => d.userId === userId && d.documentType === "cnic_front" && !d.deletedAt
  );
  if (!cnicFront) {
    res.status(400).json({
      error: "CNIC_DOCUMENT_REQUIRED",
      message: "Please submit your CNIC front document before live facial verification.",
    });
    return;
  }

  let selfieDoc;
  let selfieCleanB64: string;
  try {
    selfieDoc = storePrivateKycDocument({
      userId,
      kycId: rec.id,
      documentType: "live_selfie_ephemeral",
      base64Image: parsed.data.selfieBase64,
    });
    selfieCleanB64 = decryptDocumentBytes(selfieDoc.encryptedDataEnvelope).toString("base64");
  } catch (err) {
    res.status(400).json({ error: "INVALID_SELFIE_IMAGE", message: (err as Error).message });
    return;
  }

  const idDocCleanB64 = decryptDocumentBytes(cnicFront.encryptedDataEnvelope).toString("base64");

  const result = await runLiveFaceAndLivenessVerification({
    selfieBase64: selfieCleanB64,
    idDocumentBase64: idDocCleanB64,
    captureSource: parsed.data.captureSource,
    livenessChallengePassedClientSide: parsed.data.livenessChallengePassedClientSide,
  });

  const nowIso = new Date().toISOString();
  rec.faceStatus = result.faceStatus;
  rec.livenessStatus = result.livenessStatus;
  rec.faceConfidence = result.faceConfidence;
  rec.livenessScore = result.livenessScore;
  rec.faceProvider = result.provider;
  rec.faceProviderRef = result.providerReference;
  rec.faceFailureReason = result.failureReason;
  if (result.faceStatus === "passed" && result.livenessStatus === "passed") {
    rec.faceVerifiedAt = nowIso;
    // Data minimization: immediately mark ephemeral selfie deleted once provider match succeeds
    selfieDoc.deletedAt = nowIso;
    selfieDoc.encryptedDataEnvelope = "";
  }
  rec.state = computeNextKycState(rec);
  rec.updatedAt = nowIso;

  recordKycAttempt({
    userId,
    kycId: rec.id,
    factor: "face",
    outcome: result.timedOut
      ? "timeout"
      : result.faceStatus === "passed"
      ? "passed"
      : result.faceStatus === "provider_unconfigured"
      ? "provider_unconfigured"
      : result.faceStatus === "manual_review"
      ? "manual_review"
      : "failed",
    providerName: result.provider,
    providerReference: result.providerReference,
    confidenceScore: result.faceConfidence,
    failureReason: result.failureReason,
  });

  recordKycAttempt({
    userId,
    kycId: rec.id,
    factor: "liveness",
    outcome: result.timedOut
      ? "timeout"
      : result.livenessStatus === "passed"
      ? "passed"
      : result.livenessStatus === "provider_unconfigured"
      ? "provider_unconfigured"
      : result.livenessStatus === "manual_review"
      ? "manual_review"
      : "failed",
    providerName: result.provider,
    providerReference: result.providerReference,
    confidenceScore: result.livenessScore,
    failureReason: result.livenessStatus === "passed" ? undefined : result.failureReason,
  });

  if (result.faceStatus === "failed" || result.livenessStatus === "failed") {
    store.pushNotification(
      userId,
      "security_alert",
      "Facial Verification Needs Attention",
      result.failureReason || "Live facial verification could not be confirmed. You may retry or await Admin review.",
      { factor: "face" }
    );
  }

  res.json({
    faceStatus: rec.faceStatus,
    livenessStatus: rec.livenessStatus,
    provider: result.provider,
    providerConfigured: result.providerConfigured,
    confidence: result.faceConfidence,
    livenessScore: result.livenessScore,
    failureReason: result.failureReason,
    kyc: serializeVoterKycSummary(rec),
  });
});

// ============================================================================
// 7. DEVICE BIOMETRIC ENROLLMENT & STEP-UP AUTH (ZERO RAW BIOMETRIC TEMPLATES!)
// ============================================================================
kycRouter.post("/biometric/enroll", requireAuth, (req: AuthenticatedRequest, res) => {
  // Explicitly reject any attempt to transmit raw fingerprint images or biometric templates
  const rawBody = req.body as Record<string, unknown>;
  if (
    "fingerprintImage" in rawBody ||
    "biometricTemplate" in rawBody ||
    "rawBiometricData" in rawBody
  ) {
    res.status(400).json({
      error: "RAW_BIOMETRIC_FORBIDDEN",
      message:
        "VOTEX strictly forbids collecting, transmitting, or storing raw fingerprint images or biometric templates.",
    });
    return;
  }

  const schema = z.object({
    available: z.boolean(),
    enabled: z.boolean(),
    method: z.enum(["fingerprint", "face_id", "touch_id", "windows_hello", "none"]),
    platform: z.enum(["android", "ios", "windows", "web"]),
    localAuthVerified: z.boolean().default(false),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const userId = req.user!.userId;
  const rec = ensureKycRecord(userId);
  const nowIso = new Date().toISOString();

  if (!parsed.data.available) {
    rec.biometricStatus = "not_available";
    rec.biometricMethod = "none";
    rec.biometricPlatform = parsed.data.platform;
  } else if (parsed.data.enabled && parsed.data.localAuthVerified) {
    rec.biometricStatus = "enabled";
    rec.biometricMethod = parsed.data.method;
    rec.biometricPlatform = parsed.data.platform;
    rec.biometricEnrolledAt = nowIso;
  } else {
    rec.biometricStatus = "not_enrolled";
    rec.biometricMethod = "none";
    rec.biometricPlatform = parsed.data.platform;
  }

  rec.state = computeNextKycState(rec);
  rec.updatedAt = nowIso;

  recordKycAttempt({
    userId,
    kycId: rec.id,
    factor: "biometric",
    outcome: rec.biometricStatus === "enabled" ? "passed" : "manual_review",
    providerName: `PLATFORM_BIOMETRICS_${parsed.data.platform.toUpperCase()}`,
    failureReason:
      rec.biometricStatus === "not_available"
        ? "No compatible device biometric hardware detected; password/OTP fallback active."
        : undefined,
  });

  res.json({
    biometricStatus: rec.biometricStatus,
    disclaimer:
      "Device biometric authentication protects local account & ballot confirmation only and is distinct from official NADRA CNIC fingerprint verification.",
    kyc: serializeVoterKycSummary(rec),
  });
});

kycRouter.post("/biometric/confirm-action", requireAuth, (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    method: z.enum(["fingerprint", "face_id", "touch_id", "windows_hello", "password_fallback"]),
    authenticated: z.literal(true),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "STEP_UP_AUTH_FAILED", message: "Biometric or fallback re-authentication required." });
    return;
  }

  const rawToken = generateSecureToken(24);
  const tokenHash = sha256Hex(rawToken);
  const nowIso = new Date().toISOString();
  const expiresAt = new Date(Date.now() + 2 * 60_000).toISOString();

  store.biometricStepUpTokens.set(tokenHash, {
    tokenHash,
    userId: req.user!.userId,
    method: parsed.data.method,
    expiresAt,
    createdAt: nowIso,
  });

  res.json({ stepUpToken: rawToken, method: parsed.data.method, expiresAt });
});

// ============================================================================
// 8. PRIVATE SIGNED DOCUMENT DOWNLOAD (Owner or Authorized Admin Only!)
// ============================================================================
kycRouter.get("/documents/:docId", requireAuth, (req: AuthenticatedRequest, res) => {
  const docId = String(req.params.docId);
  const doc = store.kycDocuments.get(docId);
  if (!doc || doc.deletedAt) {
    res.status(404).json({ error: "DOCUMENT_NOT_FOUND", message: "Identity document not found or already purged." });
    return;
  }

  const requesterId = req.user!.userId;
  const isOwner = doc.userId === requesterId;
  const isAdmin = req.user!.role === "admin";
  if (!isOwner && !isAdmin) {
    store.appendAuditLog({
      actorUserId: requesterId,
      actorRole: req.user!.role,
      action: "UNAUTHORIZED_KYC_DOCUMENT_ACCESS_BLOCKED",
      entityType: "kyc_document",
      entityId: docId,
      payload: { targetOwner: doc.userId },
    });
    res.status(403).json({
      error: "FORBIDDEN_DOCUMENT_ACCESS",
      message: "You are not authorized to access another applicant's private identity documents.",
    });
    return;
  }

  // Require valid short-lived signed access token when accessed by admin
  if (isAdmin && !isOwner) {
    const token = String(req.query.accessToken || "");
    if (!verifyDocumentAccessToken(token, docId, requesterId)) {
      res.status(403).json({
        error: "INVALID_OR_EXPIRED_DOCUMENT_TOKEN",
        message: "A valid short-lived signed document access token is required.",
      });
      return;
    }

    const kyc = ensureKycRecord(doc.userId);
    const adminUser = store.users.get(requesterId);
    store.kycAdminReviews.unshift({
      id: uuidv4(),
      kycId: kyc.id,
      applicantUserId: doc.userId,
      adminUserId: requesterId,
      adminName: adminUser?.fullName || "Admin",
      action: "view_document",
      reason: `Viewed ${doc.documentType} during KYC verification review`,
      previousState: kyc.state,
      newState: kyc.state,
      createdAt: new Date().toISOString(),
    });
  }

  const rawBytes = decryptDocumentBytes(doc.encryptedDataEnvelope);
  res.setHeader("Content-Type", doc.mimeType);
  res.setHeader("Cache-Control", "no-store, private");
  res.send(rawBytes);
});

// Helper exported for Admin KYC route to issue short-lived signed tokens
export { signDocumentAccessToken };
