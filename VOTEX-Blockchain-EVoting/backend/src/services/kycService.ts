import crypto from "crypto";
import { v4 as uuidv4 } from "uuid";
import { env } from "../config/env";
import { encryptCnic, decryptCnic, hashCnicBlindIndex } from "../crypto/security";
import { KycDocumentRecord, KycState, KycVerificationRecord } from "../models/types";
import { store } from "../store/dataStore";

// ============================================================================
// 1. INTERNATIONAL & PAKISTAN E.164 PHONE NORMALIZATION & MASKING
// ============================================================================

export function normalizePhoneE164(raw: string): string {
  const cleaned = raw.replace(/[\s\-().]/g, "");
  // Convert Pakistani local 03XXXXXXXXX -> +923XXXXXXXXX
  if (/^03\d{9}$/.test(cleaned)) {
    return `+92${cleaned.slice(1)}`;
  }
  if (/^\+[1-9]\d{7,14}$/.test(cleaned)) {
    return cleaned;
  }
  throw new Error("Invalid mobile number. Use E.164 format (e.g., +923001234567) or 03XXXXXXXXX.");
}

export function maskPhoneNumber(phoneE164: string): string {
  if (phoneE164.length < 7) return "****";
  return `${phoneE164.slice(0, 4)} **** ${phoneE164.slice(-4)}`;
}

export function hashMobileBlindIndex(phoneE164: string): string {
  return hashCnicBlindIndex(`mobile:${phoneE164}`);
}

// ============================================================================
// 2. SECURE PRIVATE DOCUMENT VALIDATION & AES-256-GCM ENCRYPTION
// ============================================================================

const MAX_DOC_BYTES = 5 * 1024 * 1024; // 5 MB

export function detectAndValidateImageBytes(base64Input: string): {
  bytes: Buffer;
  mimeType: "image/jpeg" | "image/png" | "image/webp";
  sha256Digest: string;
} {
  // Strip optional data URI prefix
  const stripped = base64Input.replace(/^data:image\/[a-zA-Z0-9.+-]+;base64,/, "").trim();
  if (!stripped) {
    throw new Error("Empty image payload.");
  }
  const bytes = Buffer.from(stripped, "base64");
  if (bytes.length < 16) {
    throw new Error("Image payload is too small or corrupted.");
  }
  if (bytes.length > MAX_DOC_BYTES) {
    throw new Error("Image exceeds maximum allowed size of 5 MB.");
  }

  // Strict magic-byte validation (prevents polyglot/HTML/script upload attacks)
  let mimeType: "image/jpeg" | "image/png" | "image/webp" | null = null;
  if (bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    mimeType = "image/jpeg";
  } else if (
    bytes[0] === 0x89 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x4e &&
    bytes[3] === 0x47
  ) {
    mimeType = "image/png";
  } else if (
    bytes.slice(0, 4).toString("ascii") === "RIFF" &&
    bytes.slice(8, 12).toString("ascii") === "WEBP"
  ) {
    mimeType = "image/webp";
  }

  if (!mimeType) {
    throw new Error("Unsupported file signature. Only genuine JPEG, PNG, or WebP images are accepted.");
  }

  const sha256Digest = crypto.createHash("sha256").update(bytes).digest("hex");
  return { bytes, mimeType, sha256Digest };
}

export function encryptDocumentBytes(bytes: Buffer): string {
  return encryptCnic(bytes.toString("base64"));
}

export function decryptDocumentBytes(envelope: string): Buffer {
  const b64 = decryptCnic(envelope);
  return Buffer.from(b64, "base64");
}

/**
 * Generates a short-lived HMAC-signed access token (5 minutes) for viewing a private KYC document.
 * Bound strictly to docId + requesterUserId so links cannot be shared publicly!
 */
export function signDocumentAccessToken(docId: string, requesterUserId: string, ttlSeconds = 300): string {
  const exp = Math.floor(Date.now() / 1000) + ttlSeconds;
  const payload = `${docId}:${requesterUserId}:${exp}`;
  const sig = crypto
    .createHmac("sha256", env.kycDocSigningSecret)
    .update(payload)
    .digest("hex");
  return Buffer.from(`${payload}:${sig}`).toString("base64url");
}

export function verifyDocumentAccessToken(
  token: string,
  expectedDocId: string,
  expectedRequesterUserId: string
): boolean {
  try {
    const decoded = Buffer.from(token, "base64url").toString("utf8");
    const parts = decoded.split(":");
    if (parts.length !== 4) return false;
    const [docId, requesterUserId, expStr, sig] = parts;
    if (docId !== expectedDocId || requesterUserId !== expectedRequesterUserId) return false;
    const exp = Number(expStr);
    if (!Number.isFinite(exp) || Math.floor(Date.now() / 1000) > exp) return false;

    const expectedSig = crypto
      .createHmac("sha256", env.kycDocSigningSecret)
      .update(`${docId}:${requesterUserId}:${expStr}`)
      .digest("hex");
    return crypto.timingSafeEqual(Buffer.from(sig, "hex"), Buffer.from(expectedSig, "hex"));
  } catch {
    return false;
  }
}

// ============================================================================
// 3. AUTHORITATIVE VERIFICATION STATE MACHINE
// ============================================================================

export function ensureKycRecord(userId: string): KycVerificationRecord {
  const existing = store.kycVerifications.get(userId);
  if (existing) return existing;

  const user = store.users.get(userId);
  const profile = store.findVoterProfileByUserId(userId);
  const now = new Date().toISOString();
  const shortRef = crypto.randomBytes(3).toString("hex").toUpperCase();
  const record: KycVerificationRecord = {
    id: uuidv4(),
    userId,
    voterProfileId: profile?.id,
    registrationReference: `VTX-KYC-${new Date().getFullYear()}-${shortRef}`,
    state: "MOBILE_PENDING",
    mobileStatus: "pending",
    mobileMasked: user?.phone ? safeMaskRawPhone(user.phone) : undefined,
    emailStatus: user?.emailVerified ? "verified" : "pending",
    emailVerifiedAt: user?.emailVerified ? now : undefined,
    cnicStatus: profile ? "format_validated" : "pending",
    cnicFormatValid: Boolean(profile),
    faceStatus: "pending",
    livenessStatus: "pending",
    biometricStatus: "not_enrolled",
    biometricMethod: "none",
    consentAccepted: false,
    isFlagged: false,
    additionalDocsRequested: false,
    createdAt: now,
    updatedAt: now,
  };
  store.kycVerifications.set(userId, record);
  return record;
}

function safeMaskRawPhone(raw: string): string {
  try {
    return maskPhoneNumber(normalizePhoneE164(raw));
  } catch {
    return raw.length > 4 ? `****${raw.slice(-4)}` : "****";
  }
}

/**
 * Recomputes the next authoritative KYC state from individual factor statuses.
 * Terminal/admin-controlled states (APPROVED, REJECTED, SUSPENDED, REVERIFICATION_REQUIRED)
 * are preserved unless explicitly transitioned by authorized workflow actions.
 */
export function computeNextKycState(rec: KycVerificationRecord): KycState {
  if (rec.state === "SUSPENDED" || rec.state === "REJECTED" || rec.state === "APPROVED") {
    return rec.state;
  }
  if (rec.state === "REVERIFICATION_REQUIRED") {
    return rec.state;
  }
  if (rec.mobileStatus !== "verified") {
    return "MOBILE_PENDING";
  }
  if (rec.emailStatus !== "verified") {
    return "EMAIL_PENDING";
  }
  if (!rec.cnicDocumentSubmittedAt || rec.cnicStatus === "pending" || rec.cnicStatus === "format_validated") {
    return "IDENTITY_DOCUMENT_PENDING";
  }
  if (rec.faceStatus === "pending" || rec.livenessStatus === "pending") {
    return "FACE_VERIFICATION_PENDING";
  }
  if (rec.biometricStatus === "not_enrolled") {
    return "BIOMETRIC_SETUP_PENDING";
  }
  if (
    rec.cnicStatus === "official_verified" &&
    rec.faceStatus === "passed" &&
    rec.livenessStatus === "passed"
  ) {
    return "MANUAL_REVIEW";
  }
  if (
    rec.cnicStatus === "manual_review" ||
    rec.cnicStatus === "document_submitted" ||
    rec.faceStatus === "manual_review" ||
    rec.faceStatus === "provider_unconfigured" ||
    rec.faceStatus === "failed" ||
    rec.livenessStatus === "failed" ||
    rec.livenessStatus === "provider_unconfigured"
  ) {
    return "MANUAL_REVIEW";
  }
  return "OFFICIAL_VERIFICATION_PENDING";
}

export function computeKycProgressPercent(rec: KycVerificationRecord): number {
  let score = 0;
  if (rec.mobileStatus === "verified") score += 18;
  if (rec.emailStatus === "verified") score += 18;
  if (rec.cnicDocumentSubmittedAt) score += 18;
  if (rec.faceStatus === "passed") score += 18;
  else if (rec.faceStatus === "manual_review" || rec.faceStatus === "provider_unconfigured") score += 10;
  if (rec.biometricStatus === "enabled" || rec.biometricStatus === "not_available") score += 10;
  if (rec.state === "APPROVED") score = 100;
  return Math.min(100, score);
}

export function recordKycAttempt(params: {
  userId: string;
  kycId: string;
  factor: "mobile" | "email" | "cnic" | "face" | "liveness" | "biometric" | "official_id" | "consent";
  outcome: "initiated" | "passed" | "failed" | "manual_review" | "provider_unconfigured" | "timeout" | "rate_limited";
  providerName: string;
  providerReference?: string;
  confidenceScore?: number;
  failureReason?: string;
}) {
  store.kycAttempts.unshift({
    id: uuidv4(),
    ...params,
    createdAt: new Date().toISOString(),
  });
}

export function storePrivateKycDocument(params: {
  userId: string;
  kycId: string;
  documentType: KycDocumentRecord["documentType"];
  base64Image: string;
}): KycDocumentRecord {
  const { bytes, mimeType, sha256Digest } = detectAndValidateImageBytes(params.base64Image);
  const now = new Date();
  const deleteAt =
    params.documentType === "live_selfie_ephemeral"
      ? new Date(now.getTime() + env.kycSelfieRetentionHours * 3600_000)
      : new Date(now.getTime() + env.kycDocRetentionDays * 86400_000);

  const doc: KycDocumentRecord = {
    id: uuidv4(),
    userId: params.userId,
    kycId: params.kycId,
    documentType: params.documentType,
    mimeType,
    sizeBytes: bytes.length,
    sha256Digest,
    encryptedDataEnvelope: encryptDocumentBytes(bytes),
    retentionDeleteAt: deleteAt.toISOString(),
    uploadedAt: now.toISOString(),
  };
  store.kycDocuments.set(doc.id, doc);
  return doc;
}

export function serializeVoterKycSummary(rec: KycVerificationRecord) {
  const docs = Array.from(store.kycDocuments.values())
    .filter((d) => d.userId === rec.userId && !d.deletedAt)
    .map((d) => ({
      id: d.id,
      documentType: d.documentType,
      mimeType: d.mimeType,
      sizeBytes: d.sizeBytes,
      uploadedAt: d.uploadedAt,
      retentionDeleteAt: d.retentionDeleteAt,
    }));

  const attempts = store.kycAttempts
    .filter((a) => a.kycId === rec.id)
    .slice(0, 20)
    .map((a) => ({
      id: a.id,
      factor: a.factor,
      outcome: a.outcome,
      providerName: a.providerName,
      failureReason: a.failureReason,
      createdAt: a.createdAt,
    }));

  return {
    registrationReference: rec.registrationReference,
    state: rec.state,
    progressPercent: computeKycProgressPercent(rec),
    consentAccepted: rec.consentAccepted,
    consentAcceptedAt: rec.consentAcceptedAt,
    factors: {
      mobile: {
        status: rec.mobileStatus,
        maskedValue: rec.mobileMasked,
        verifiedAt: rec.mobileVerifiedAt,
      },
      email: {
        status: rec.emailStatus,
        verifiedAt: rec.emailVerifiedAt,
      },
      cnic: {
        status: rec.cnicStatus,
        formatValid: rec.cnicFormatValid,
        documentSubmittedAt: rec.cnicDocumentSubmittedAt,
        officialVerifiedAt: rec.cnicOfficialVerifiedAt,
        providerStatus: rec.cnicProviderStatus,
      },
      face: {
        status: rec.faceStatus,
        confidence: rec.faceConfidence,
        failureReason: rec.faceFailureReason,
        verifiedAt: rec.faceVerifiedAt,
      },
      liveness: {
        status: rec.livenessStatus,
        score: rec.livenessScore,
      },
      biometric: {
        status: rec.biometricStatus,
        method: rec.biometricMethod,
        platform: rec.biometricPlatform,
        enrolledAt: rec.biometricEnrolledAt,
        disclaimer:
          "Device biometric authentication protects your account & ballot confirmation locally and is NOT official NADRA fingerprint verification.",
      },
      adminApproval: {
        status:
          rec.state === "APPROVED"
            ? "approved"
            : rec.state === "REJECTED"
            ? "rejected"
            : rec.state === "SUSPENDED"
            ? "suspended"
            : rec.state === "REVERIFICATION_REQUIRED"
            ? "reverification_required"
            : "under_review",
        reason: rec.adminDecisionReason,
        additionalDocsRequested: rec.additionalDocsRequested,
        additionalDocsMessage: rec.additionalDocsMessage,
        reverificationFactors: rec.reverificationFactors || [],
        reviewedAt: rec.adminReviewedAt,
      },
    },
    documentsCount: docs.length,
    documents: docs,
    attempts,
    updatedAt: rec.updatedAt,
  };
}
