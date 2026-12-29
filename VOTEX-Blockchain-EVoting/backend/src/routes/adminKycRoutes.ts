import { Router } from "express";
import { v4 as uuidv4 } from "uuid";
import { z } from "zod";
import { getKycProviderConfigurationStatus } from "../adapters/kycProviderAdapters";
import { decryptCnic } from "../crypto/security";
import { AuthenticatedRequest, requireAuth, requireRole } from "../middleware/auth";
import {
  computeKycProgressPercent,
  ensureKycRecord,
  signDocumentAccessToken,
} from "../services/kycService";
import { store } from "../store/dataStore";

export const adminKycRouter = Router();
adminKycRouter.use(requireAuth, requireRole("admin"));

// ============================================================================
// 1. GET /api/v1/admin/kyc/overview — Enterprise KYC Command Metrics
//    STRICT PRIVACY: Zero individual ballot choices or ballot_metadata links!
// ============================================================================
adminKycRouter.get("/overview", (_req, res) => {
  // Ensure every registered voter has a KYC record
  for (const vp of store.voterProfiles.values()) {
    ensureKycRecord(vp.userId);
  }

  const records = Array.from(store.kycVerifications.values());
  const incompleteStates = new Set([
    "NOT_STARTED",
    "MOBILE_PENDING",
    "EMAIL_PENDING",
    "IDENTITY_DOCUMENT_PENDING",
    "FACE_VERIFICATION_PENDING",
    "BIOMETRIC_SETUP_PENDING",
  ]);

  res.json({
    metrics: {
      totalApplications: records.length,
      pendingVerification: records.filter(
        (r) => r.state === "OFFICIAL_VERIFICATION_PENDING" || r.state === "MANUAL_REVIEW"
      ).length,
      manualReviewQueue: records.filter((r) => r.state === "MANUAL_REVIEW").length,
      fullyVerifiedApproved: records.filter((r) => r.state === "APPROVED").length,
      rejectedApplications: records.filter((r) => r.state === "REJECTED").length,
      flaggedApplications: records.filter((r) => r.isFlagged).length,
      incompleteVerification: records.filter((r) => incompleteStates.has(r.state)).length,
      reverificationRequired: records.filter((r) => r.state === "REVERIFICATION_REQUIRED").length,
      suspendedApplications: records.filter((r) => r.state === "SUSPENDED").length,
    },
    providers: getKycProviderConfigurationStatus(),
    recentActivity: store.kycAttempts.slice(0, 12),
    recentReviews: store.kycAdminReviews.slice(0, 10),
  });
});

// ============================================================================
// 2. GET /api/v1/admin/kyc/applications — Searchable & Filterable KYC Queue
//    Masks CNIC and Mobile in list views (least-privilege PII protection).
// ============================================================================
adminKycRouter.get("/applications", (req, res) => {
  for (const vp of store.voterProfiles.values()) {
    ensureKycRecord(vp.userId);
  }

  const search = String(req.query.search || "").trim().toLowerCase();
  const filter = String(req.query.filter || "all").toLowerCase();

  let list = Array.from(store.kycVerifications.values()).map((rec) => {
    const user = store.users.get(rec.userId);
    const profile = store.findVoterProfileByUserId(rec.userId);
    return {
      kycId: rec.id,
      userId: rec.userId,
      voterProfileId: profile?.id,
      registrationReference: rec.registrationReference,
      fullName: user?.fullName || "Unknown Applicant",
      email: user?.email || "",
      mobileMasked: rec.mobileMasked || "Unverified",
      cnicMasked: profile?.cnicMasked || "Not Submitted",
      constituency: profile?.constituency || "NA-01",
      state: rec.state,
      progressPercent: computeKycProgressPercent(rec),
      isFlagged: rec.isFlagged,
      flagReason: rec.flagReason,
      mobileStatus: rec.mobileStatus,
      emailStatus: rec.emailStatus,
      cnicStatus: rec.cnicStatus,
      faceStatus: rec.faceStatus,
      livenessStatus: rec.livenessStatus,
      biometricStatus: rec.biometricStatus,
      faceConfidence: rec.faceConfidence,
      livenessScore: rec.livenessScore,
      submittedAt: rec.createdAt,
      updatedAt: rec.updatedAt,
    };
  });

  if (filter === "pending") {
    list = list.filter(
      (a) => a.state === "MANUAL_REVIEW" || a.state === "OFFICIAL_VERIFICATION_PENDING"
    );
  } else if (filter === "approved") {
    list = list.filter((a) => a.state === "APPROVED");
  } else if (filter === "rejected") {
    list = list.filter((a) => a.state === "REJECTED");
  } else if (filter === "flagged") {
    list = list.filter((a) => a.isFlagged);
  } else if (filter === "incomplete") {
    list = list.filter((a) =>
      [
        "NOT_STARTED",
        "MOBILE_PENDING",
        "EMAIL_PENDING",
        "IDENTITY_DOCUMENT_PENDING",
        "FACE_VERIFICATION_PENDING",
        "BIOMETRIC_SETUP_PENDING",
      ].includes(a.state)
    );
  } else if (filter === "reverification") {
    list = list.filter((a) => a.state === "REVERIFICATION_REQUIRED");
  } else if (filter === "suspended") {
    list = list.filter((a) => a.state === "SUSPENDED");
  }

  if (search) {
    list = list.filter(
      (a) =>
        a.fullName.toLowerCase().includes(search) ||
        a.registrationReference.toLowerCase().includes(search) ||
        a.cnicMasked.toLowerCase().includes(search) ||
        a.email.toLowerCase().includes(search)
    );
  }

  list.sort((a, b) => b.updatedAt.localeCompare(a.updatedAt));
  res.json({ applications: list });
});

// ============================================================================
// 3. GET /api/v1/admin/kyc/applications/:userId — Applicant KYC Evidence Dossier
// ============================================================================
adminKycRouter.get("/applications/:userId", (req: AuthenticatedRequest, res) => {
  const userId = String(req.params.userId);
  const user = store.users.get(userId);
  if (!user || user.role !== "voter") {
    res.status(404).json({ error: "APPLICANT_NOT_FOUND", message: "Voter applicant not found." });
    return;
  }

  const profile = store.findVoterProfileByUserId(userId);
  const rec = ensureKycRecord(userId);
  const adminId = req.user!.userId;

  const docs = Array.from(store.kycDocuments.values())
    .filter((d) => d.userId === userId && !d.deletedAt)
    .map((d) => {
      const accessToken = signDocumentAccessToken(d.id, adminId, 300);
      return {
        id: d.id,
        documentType: d.documentType,
        mimeType: d.mimeType,
        sizeBytes: d.sizeBytes,
        sha256Digest: d.sha256Digest,
        uploadedAt: d.uploadedAt,
        retentionDeleteAt: d.retentionDeleteAt,
        signedUrl: `/api/v1/kyc/documents/${d.id}?accessToken=${encodeURIComponent(accessToken)}`,
      };
    });

  const attempts = store.kycAttempts.filter((a) => a.kycId === rec.id);
  const reviewHistory = store.kycAdminReviews.filter((r) => r.kycId === rec.id);

  store.appendAuditLog({
    actorUserId: adminId,
    actorRole: "admin",
    action: "ADMIN_KYC_DOSSIER_INSPECTED",
    entityType: "kyc_verification",
    entityId: rec.id,
    payload: { applicantRef: rec.registrationReference },
  });

  res.json({
    applicant: {
      userId: user.id,
      fullName: user.fullName,
      email: user.email,
      mobileMasked: rec.mobileMasked || "Not Verified",
      accountStatus: user.status,
      cnicMasked: profile?.cnicMasked || "Not Submitted",
      age: profile?.age,
      constituency: profile?.constituency,
      address: profile?.address,
      registrationReference: rec.registrationReference,
      submittedAt: rec.createdAt,
    },
    verification: {
      state: rec.state,
      progressPercent: computeKycProgressPercent(rec),
      consentAccepted: rec.consentAccepted,
      consentVersion: rec.consentVersion,
      consentAcceptedAt: rec.consentAcceptedAt,
      mobileStatus: rec.mobileStatus,
      mobileVerifiedAt: rec.mobileVerifiedAt,
      mobileProvider: rec.mobileProvider,
      mobileProviderRef: rec.mobileProviderRef,
      emailStatus: rec.emailStatus,
      emailVerifiedAt: rec.emailVerifiedAt,
      emailProvider: rec.emailProvider,
      emailProviderRef: rec.emailProviderRef,
      cnicStatus: rec.cnicStatus,
      cnicFormatValid: rec.cnicFormatValid,
      cnicDocumentSubmittedAt: rec.cnicDocumentSubmittedAt,
      cnicProvider: rec.cnicProvider,
      cnicProviderStatus: rec.cnicProviderStatus,
      cnicProviderRef: rec.cnicProviderRef,
      faceStatus: rec.faceStatus,
      livenessStatus: rec.livenessStatus,
      faceConfidence: rec.faceConfidence,
      livenessScore: rec.livenessScore,
      faceProvider: rec.faceProvider,
      faceProviderRef: rec.faceProviderRef,
      faceFailureReason: rec.faceFailureReason,
      // Device biometric enrollment status ONLY (ZERO raw biometric templates!)
      biometricStatus: rec.biometricStatus,
      biometricMethod: rec.biometricMethod,
      biometricPlatform: rec.biometricPlatform,
      biometricEnrolledAt: rec.biometricEnrolledAt,
      isFlagged: rec.isFlagged,
      flagReason: rec.flagReason,
      additionalDocsRequested: rec.additionalDocsRequested,
      additionalDocsMessage: rec.additionalDocsMessage,
      adminDecisionReason: rec.adminDecisionReason,
      adminReviewedAt: rec.adminReviewedAt,
    },
    documents: docs,
    attempts,
    reviewHistory,
  });
});

// ============================================================================
// 4. POST /api/v1/admin/kyc/applications/:userId/unmask-cnic
//    Controlled, justified & immutably audited access to full CNIC value.
// ============================================================================
adminKycRouter.post("/applications/:userId/unmask-cnic", (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    reason: z.string().min(8).max(300),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({
      error: "JUSTIFICATION_REQUIRED",
      message: "A documented justification reason (min 8 chars) is required to view full CNIC.",
    });
    return;
  }

  const userId = String(req.params.userId);
  const profile = store.findVoterProfileByUserId(userId);
  if (!profile) {
    res.status(404).json({ error: "PROFILE_NOT_FOUND", message: "Voter profile not found." });
    return;
  }

  const rec = ensureKycRecord(userId);
  const adminUser = store.users.get(req.user!.userId);
  const fullCnic = decryptCnic(profile.cnicEncrypted);

  store.kycAdminReviews.unshift({
    id: uuidv4(),
    kycId: rec.id,
    applicantUserId: userId,
    adminUserId: req.user!.userId,
    adminName: adminUser?.fullName || "Admin",
    action: "unmask_cnic",
    reason: parsed.data.reason.trim(),
    previousState: rec.state,
    newState: rec.state,
    createdAt: new Date().toISOString(),
  });

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: "admin",
    action: "SENSITIVE_CNIC_UNMASKED",
    entityType: "kyc_verification",
    entityId: rec.id,
    payload: { registrationReference: rec.registrationReference, reason: parsed.data.reason.trim() },
  });

  res.json({ fullCnic, audited: true });
});

// ============================================================================
// 5. FORBIDDEN: Admin CANNOT manually tamper with provider verification scores
// ============================================================================
adminKycRouter.patch("/applications/:userId/provider-results", (_req, res) => {
  res.status(403).json({
    error: "PROVIDER_RESULTS_IMMUTABLE",
    message:
      "Administrators are strictly prohibited from manually editing provider face, liveness, or official ID verification results.",
  });
});

// ============================================================================
// 6. POST /api/v1/admin/kyc/applications/:userId/decision
//    Auditable Admin KYC Decisions with Backend Guardrails
// ============================================================================
adminKycRouter.post("/applications/:userId/decision", (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    action: z.enum([
      "approve",
      "reject",
      "request_documents",
      "request_reverification",
      "flag",
      "unflag",
      "suspend",
      "add_note",
    ]),
    reason: z.string().max(400).optional(),
    internalNotes: z.string().max(600).optional(),
    targetFactors: z.array(z.enum(["mobile", "email", "cnic", "face", "liveness"])).optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const userId = String(req.params.userId);
  const user = store.users.get(userId);
  const profile = store.findVoterProfileByUserId(userId);
  if (!user || !profile) {
    res.status(404).json({ error: "APPLICANT_NOT_FOUND", message: "Voter applicant not found." });
    return;
  }

  const rec = ensureKycRecord(userId);
  const adminUser = store.users.get(req.user!.userId);
  const { action, reason, internalNotes, targetFactors } = parsed.data;
  const previousState = rec.state;
  const nowIso = new Date().toISOString();

  // Mandatory reason check for adverse or exception actions
  if (
    ["reject", "request_documents", "request_reverification", "flag", "suspend"].includes(action) &&
    (!reason || reason.trim().length < 5)
  ) {
    res.status(400).json({
      error: "REASON_REQUIRED",
      message: `A mandatory reason (min 5 characters) is required for action "${action}".`,
    });
    return;
  }

  if (action === "approve") {
    // BACKEND GUARDRAIL: Cannot approve applicant without mandatory verified email & mobile!
    if (rec.emailStatus !== "verified" || rec.mobileStatus !== "verified") {
      res.status(422).json({
        error: "MANDATORY_VERIFICATION_INCOMPLETE",
        message:
          "Cannot approve voter before mandatory Email and Mobile OTP verifications are completed.",
      });
      return;
    }
    // BACKEND GUARDRAIL: Cannot approve if face/liveness explicitly failed anti-spoofing!
    if (rec.livenessStatus === "failed" || rec.faceStatus === "failed") {
      res.status(422).json({
        error: "FAILED_BIOMETRIC_MATCH_BLOCKS_APPROVAL",
        message:
          "Cannot approve an applicant with a failed face match or failed liveness check. Request re-verification instead.",
      });
      return;
    }

    rec.state = "APPROVED";
    rec.isFlagged = false;
    rec.additionalDocsRequested = false;
    rec.adminDecisionReason = reason?.trim() || "Approved following KYC verification review.";
    rec.adminReviewedBy = req.user!.userId;
    rec.adminReviewedAt = nowIso;

    profile.verificationStatus = "approved";
    profile.onchainVerified = true;
    profile.evtTokenBalance = "1000000000000000000";
    profile.updatedAt = nowIso;
    user.status = "active";

    // Grant eligibility on open/scheduled elections
    for (const el of store.elections.values()) {
      if (["draft", "scheduled", "active"].includes(el.status)) {
        const exists = store.voterEligibility.some(
          (ve) => ve.electionId === el.id && ve.voterProfileId === profile.id
        );
        if (!exists) {
          store.voterEligibility.push({
            id: uuidv4(),
            electionId: el.id,
            voterProfileId: profile.id,
            userId,
            isEligible: true,
            evtMinted: true,
            createdAt: nowIso,
          });
        }
      }
    }

    store.pushNotification(
      userId,
      "approval",
      "Voter Identity Approved",
      "Your multi-layer identity verification has been approved. You are now eligible to participate in open elections.",
      { state: "APPROVED" }
    );
  } else if (action === "reject") {
    rec.state = "REJECTED";
    rec.adminDecisionReason = reason!.trim();
    rec.adminReviewedBy = req.user!.userId;
    rec.adminReviewedAt = nowIso;
    profile.verificationStatus = "rejected";
    profile.onchainVerified = false;
    profile.evtTokenBalance = "0";
    profile.updatedAt = nowIso;

    store.pushNotification(
      userId,
      "approval",
      "Voter Registration Rejected",
      `Your verification application was rejected: ${reason!.trim()}`,
      { state: "REJECTED" }
    );
  } else if (action === "request_documents") {
    rec.state = "REVERIFICATION_REQUIRED";
    rec.additionalDocsRequested = true;
    rec.additionalDocsMessage = reason!.trim();
    rec.adminDecisionReason = reason!.trim();
    rec.adminReviewedBy = req.user!.userId;
    rec.adminReviewedAt = nowIso;

    store.pushNotification(
      userId,
      "registration",
      "Additional Documents Requested",
      `Action required from Election Commission: ${reason!.trim()}`,
      { state: "REVERIFICATION_REQUIRED" }
    );
  } else if (action === "request_reverification") {
    rec.state = "REVERIFICATION_REQUIRED";
    rec.reverificationFactors = targetFactors && targetFactors.length > 0 ? targetFactors : ["face", "cnic"];
    rec.adminDecisionReason = reason!.trim();
    rec.adminReviewedBy = req.user!.userId;
    rec.adminReviewedAt = nowIso;
    if (rec.reverificationFactors.includes("face")) {
      rec.faceStatus = "pending";
      rec.livenessStatus = "pending";
    }
    if (rec.reverificationFactors.includes("cnic")) {
      rec.cnicStatus = "pending";
    }

    store.pushNotification(
      userId,
      "security_alert",
      "Re-Verification Required",
      `Please re-verify your identity: ${reason!.trim()}`,
      { factors: rec.reverificationFactors }
    );
  } else if (action === "flag") {
    rec.isFlagged = true;
    rec.flagReason = reason!.trim();
  } else if (action === "unflag") {
    rec.isFlagged = false;
    rec.flagReason = undefined;
  } else if (action === "suspend") {
    rec.state = "SUSPENDED";
    rec.isFlagged = true;
    rec.flagReason = reason!.trim();
    rec.adminDecisionReason = reason!.trim();
    rec.adminReviewedBy = req.user!.userId;
    rec.adminReviewedAt = nowIso;
    user.status = "suspended";
    profile.verificationStatus = "rejected";
    profile.evtTokenBalance = "0";

    store.pushNotification(
      userId,
      "security_alert",
      "Application Suspended Pending Investigation",
      `Your application has been suspended: ${reason!.trim()}`,
      { state: "SUSPENDED" }
    );
  }

  rec.updatedAt = nowIso;

  const reviewRecord = {
    id: uuidv4(),
    kycId: rec.id,
    applicantUserId: userId,
    adminUserId: req.user!.userId,
    adminName: adminUser?.fullName || "Admin",
    action,
    reason: reason?.trim() || "Administrative review note",
    internalNotes: internalNotes?.trim(),
    previousState,
    newState: rec.state,
    createdAt: nowIso,
  };
  store.kycAdminReviews.unshift(reviewRecord);

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: "admin",
    action: `ADMIN_KYC_${action.toUpperCase()}`,
    entityType: "kyc_verification",
    entityId: rec.id,
    payload: {
      registrationReference: rec.registrationReference,
      previousState,
      newState: rec.state,
      reason: reviewRecord.reason,
    },
  });

  res.json({
    decisionApplied: true,
    state: rec.state,
    reviewRecord,
  });
});

// ============================================================================
// 7. GET /api/v1/admin/kyc/audit-trail — Immutable KYC Review Audit Trail
// ============================================================================
adminKycRouter.get("/audit-trail", (req, res) => {
  const limit = Math.min(Number(req.query.limit || 50), 200);
  res.json({
    reviews: store.kycAdminReviews.slice(0, limit),
    total: store.kycAdminReviews.length,
  });
});
