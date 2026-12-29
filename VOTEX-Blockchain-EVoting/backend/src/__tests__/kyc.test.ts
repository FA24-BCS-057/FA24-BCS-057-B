import request from "supertest";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { createApp } from "../app";
import { store } from "../store/dataStore";

const app = createApp();

// Valid minimal 1x1 JPEG header + payload bytes (passes strict magic-byte check)
const VALID_JPEG_B64 = Buffer.from([
  0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46,
  0x49, 0x46, 0x00, 0x01, 0x01, 0x00, 0x00, 0x01,
  0x00, 0x01, 0x00, 0x00, 0xff, 0xd9,
]).toString("base64");

// Valid minimal PNG header + bytes
const VALID_PNG_B64 = Buffer.from([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a,
  0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01,
]).toString("base64");

async function login(email: string, password: string): Promise<string> {
  const res = await request(app).post("/api/v1/auth/login").send({ email, password });
  expect(res.status).toBe(200);
  return res.body.token as string;
}

async function registerFreshApplicant(suffix: string) {
  const wallet = `0x${suffix.padStart(40, "a")}`;
  const res = await request(app)
    .post("/api/v1/auth/register")
    .send({
      fullName: `Citizen Applicant ${suffix}`,
      email: `kyc.applicant.${suffix}@votex.civic`,
      password: "StrongPassword@2026!",
      phone: `+92311${suffix.padStart(7, "0").slice(0, 7)}`,
      cnic: `35202-123${suffix.padStart(4, "0").slice(0, 4)}-1`,
      age: 27,
      constituency: "NA-01 Federal Capital",
      address: "Islamabad, Pakistan",
      walletAddress: wallet,
    });
  expect(res.status).toBe(201);
  return {
    token: res.body.token as string,
    userId: res.body.user.id as string,
    wallet,
    phone: `+92311${suffix.padStart(7, "0").slice(0, 7)}`,
    cnic: `35202-123${suffix.padStart(4, "0").slice(0, 4)}-1`,
  };
}

describe("Enterprise Multi-Layer Identity Verification, Biometrics & Admin KYC Suite", () => {
  beforeEach(() => {
    store.resetForTests();
    delete process.env.FACE_PROVIDER;
    delete process.env.FACEPP_API_KEY;
    delete process.env.FACEPP_API_SECRET;
    delete process.env.NADRA_ADAPTER_MODE;
    delete process.env.NADRA_API_URL;
    delete process.env.NADRA_API_KEY;
  });

  afterEach(() => {
    vi.restoreAllMocks();
  });

  it("enforces Mobile OTP lifecycle: valid OTP, wrong OTP, cooldown, brute-force lockout, expiry, replay & duplicate mobile block", async () => {
    const app1 = await registerFreshApplicant("101");

    // 1. Send valid SMS OTP
    const send1 = await request(app)
      .post("/api/v1/kyc/mobile/send-otp")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ phone: "+923015551101" });
    expect(send1.status).toBe(200);
    expect(send1.body.sent).toBe(true);
    expect(send1.body.providerConfigured).toBe(false);
    const otp1 = send1.body.sandboxOtpPreview as string;
    expect(otp1).toMatch(/^\d{6}$/);

    // 2. Resend cooldown enforced immediately (429)
    const cooldownRes = await request(app)
      .post("/api/v1/kyc/mobile/send-otp")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ phone: "+923015551101" });
    expect(cooldownRes.status).toBe(429);
    expect(cooldownRes.body.error).toBe("OTP_RESEND_COOLDOWN");

    // 3. Incorrect mobile OTP decrements attempts & triggers brute-force lockout on 5th failure
    for (let i = 0; i < 4; i++) {
      const bad = await request(app)
        .post("/api/v1/kyc/mobile/verify-otp")
        .set("Authorization", `Bearer ${app1.token}`)
        .send({ code: "000000" });
      expect(bad.status).toBe(400);
      expect(bad.body.error).toBe("INVALID_OTP");
    }
    const locked = await request(app)
      .post("/api/v1/kyc/mobile/verify-otp")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ code: "000000" });
    expect(locked.status).toBe(429);
    expect(locked.body.error).toBe("OTP_LOCKED_BRUTE_FORCE");

    // 4. Test expired OTP on fresh applicant
    const app2 = await registerFreshApplicant("102");
    const send2 = await request(app)
      .post("/api/v1/kyc/mobile/send-otp")
      .set("Authorization", `Bearer ${app2.token}`)
      .send({ phone: "+923015551102" });
    const otp2 = send2.body.sandboxOtpPreview as string;
    // Force expiry
    store.kycOtpChallenges[0].expiresAt = new Date(Date.now() - 5000).toISOString();
    const expiredRes = await request(app)
      .post("/api/v1/kyc/mobile/verify-otp")
      .set("Authorization", `Bearer ${app2.token}`)
      .send({ code: otp2 });
    expect(expiredRes.status).toBe(400);
    expect(expiredRes.body.error).toBe("OTP_EXPIRED");

    // 5. Reset cooldown, issue fresh OTP, verify successfully, then block replay
    store.kycOtpChallenges[0].resendAvailableAt = new Date(Date.now() - 1000).toISOString();
    const send3 = await request(app)
      .post("/api/v1/kyc/mobile/send-otp")
      .set("Authorization", `Bearer ${app2.token}`)
      .send({ phone: "+923015551102" });
    expect(send3.status).toBe(200);
    const otp3 = send3.body.sandboxOtpPreview as string;

    const ok = await request(app)
      .post("/api/v1/kyc/mobile/verify-otp")
      .set("Authorization", `Bearer ${app2.token}`)
      .send({ code: otp3 });
    expect(ok.status).toBe(200);
    expect(ok.body.kyc.factors.mobile.status).toBe("verified");
    expect(ok.body.kyc.state).toBe("EMAIL_PENDING");

    // Replay same OTP -> blocked
    const replay = await request(app)
      .post("/api/v1/kyc/mobile/verify-otp")
      .set("Authorization", `Bearer ${app2.token}`)
      .send({ code: otp3 });
    expect(replay.status).toBe(400);
    expect(replay.body.error).toBe("OTP_ALREADY_USED");

    // 6. Duplicate verified mobile number blocked on another account (409)
    const app3 = await registerFreshApplicant("103");
    const dupPhone = await request(app)
      .post("/api/v1/kyc/mobile/send-otp")
      .set("Authorization", `Bearer ${app3.token}`)
      .send({ phone: "+923015551102" });
    expect(dupPhone.status).toBe(409);
    expect(dupPhone.body.error).toBe("DUPLICATE_VERIFIED_MOBILE");
  });

  it("enforces Email OTP & verification link token (valid, invalid, expired)", async () => {
    const app1 = await registerFreshApplicant("201");
    const send = await request(app)
      .post("/api/v1/kyc/email/send-otp")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({});
    expect(send.status).toBe(200);
    const linkToken = send.body.sandboxLinkTokenPreview as string;

    // Invalid token
    const bad = await request(app)
      .post("/api/v1/kyc/email/verify")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ token: "wrong-token-0123456789abcdef" });
    expect(bad.status).toBe(400);
    expect(bad.body.error).toBe("INVALID_EMAIL_TOKEN");

    // Expired link
    store.kycOtpChallenges[0].expiresAt = new Date(Date.now() - 1000).toISOString();
    const expired = await request(app)
      .post("/api/v1/kyc/email/verify")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ token: linkToken });
    expect(expired.status).toBe(400);
    expect(expired.body.error).toBe("TOKEN_EXPIRED");

    // Valid token verification after reissue
    store.kycOtpChallenges[0].resendAvailableAt = new Date(Date.now() - 1000).toISOString();
    const resend = await request(app)
      .post("/api/v1/kyc/email/send-otp")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({});
    const ok = await request(app)
      .post("/api/v1/kyc/email/verify")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ token: resend.body.sandboxLinkTokenPreview });
    expect(ok.status).toBe(200);
    expect(ok.body.kyc.factors.email.status).toBe("verified");
  });

  it("validates CNIC format, rejects bad uploads, NEVER fakes official NADRA verification, and tests Face++ match/mismatch/liveness/timeout", async () => {
    const app1 = await registerFreshApplicant("301");

    // Must accept consent first
    const noConsent = await request(app)
      .post("/api/v1/kyc/cnic/submit")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ cnic: app1.cnic, cnicFrontBase64: VALID_JPEG_B64 });
    expect(noConsent.status).toBe(400);
    expect(noConsent.body.error).toBe("CONSENT_REQUIRED");

    await request(app)
      .post("/api/v1/kyc/consent")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ accepted: true });

    // Invalid CNIC format rejected
    const badCnic = await request(app)
      .post("/api/v1/kyc/cnic/submit")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ cnic: "12345-BAD-1", cnicFrontBase64: VALID_JPEG_B64 });
    expect(badCnic.status).toBe(400);
    expect(badCnic.body.error).toBe("INVALID_CNIC_FORMAT");

    // Non-image polyglot file signature rejected
    const badMime = await request(app)
      .post("/api/v1/kyc/cnic/submit")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ cnic: app1.cnic, cnicFrontBase64: Buffer.from("<html><script>alert(1)</script></html>").toString("base64") });
    expect(badMime.status).toBe(400);
    expect(badMime.body.error).toBe("INVALID_DOCUMENT_UPLOAD");

    // Valid CNIC upload WITHOUT official NADRA credentials -> MUST be "manual_review" (NEVER "official_verified")
    const submitCnic = await request(app)
      .post("/api/v1/kyc/cnic/submit")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ cnic: app1.cnic, cnicFrontBase64: VALID_JPEG_B64, cnicBackBase64: VALID_PNG_B64 });
    expect(submitCnic.status).toBe(200);
    expect(submitCnic.body.cnicStatus).toBe("manual_review");
    expect(submitCnic.body.officialProviderConfigured).toBe(false);

    // Face verification WITHOUT configured provider -> MUST be "provider_unconfigured" (NEVER "passed")
    const unconfFace = await request(app)
      .post("/api/v1/kyc/face/verify")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ selfieBase64: VALID_JPEG_B64, captureSource: "live_camera" });
    expect(unconfFace.status).toBe(200);
    expect(unconfFace.body.faceStatus).toBe("provider_unconfigured");
    expect(unconfFace.body.livenessStatus).toBe("provider_unconfigured");

    // Non-live gallery upload rejected immediately
    const galleryReject = await request(app)
      .post("/api/v1/kyc/face/verify")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ selfieBase64: VALID_JPEG_B64, captureSource: "gallery_rejected" });
    expect(galleryReject.status).toBe(200);
    expect(galleryReject.body.faceStatus).toBe("failed");
    expect(galleryReject.body.livenessStatus).toBe("failed");

    // Enable Face++ provider via env and mock live HTTP responses for:
    // (a) Face mismatch, (b) Liveness spoof failure, (c) Timeout, (d) Genuine match pass
    process.env.FACE_PROVIDER = "FACEPP";
    process.env.FACEPP_API_KEY = "test-key";
    process.env.FACEPP_API_SECRET = "test-secret";

    // (a) Face mismatch (confidence 41.2)
    vi.spyOn(globalThis, "fetch").mockResolvedValueOnce(
      new Response(JSON.stringify({ request_id: "fp-mismatch", confidence: 41.2, liveness_score: 94.0 }), { status: 200 })
    );
    const mismatch = await request(app)
      .post("/api/v1/kyc/face/verify")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ selfieBase64: VALID_JPEG_B64, captureSource: "live_camera" });
    expect(mismatch.body.faceStatus).toBe("failed");
    expect(mismatch.body.confidence).toBe(41.2);

    // (b) Liveness spoof detected
    vi.spyOn(globalThis, "fetch").mockResolvedValueOnce(
      new Response(JSON.stringify({ request_id: "fp-spoof", confidence: 88.5, liveness_score: 18.0, spoof_detected: true }), { status: 200 })
    );
    const spoof = await request(app)
      .post("/api/v1/kyc/face/verify")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ selfieBase64: VALID_JPEG_B64, captureSource: "live_camera" });
    expect(spoof.body.livenessStatus).toBe("failed");

    // (c) Provider timeout / network failure -> graceful manual_review
    vi.spyOn(globalThis, "fetch").mockRejectedValue(new Error("AbortError: timeout"));
    const timedOut = await request(app)
      .post("/api/v1/kyc/face/verify")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ selfieBase64: VALID_JPEG_B64, captureSource: "live_camera" });
    expect(timedOut.status).toBe(200);
    expect(timedOut.body.faceStatus).toBe("manual_review");

    // (d) Live provider genuine pass (confidence 92.4, liveness 95.1)
    vi.restoreAllMocks();
    vi.spyOn(globalThis, "fetch").mockResolvedValueOnce(
      new Response(JSON.stringify({ request_id: "fp-pass", confidence: 92.4, liveness_score: 95.1 }), { status: 200 })
    );
    const pass = await request(app)
      .post("/api/v1/kyc/face/verify")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ selfieBase64: VALID_JPEG_B64, captureSource: "live_camera" });
    expect(pass.body.faceStatus).toBe("passed");
    expect(pass.body.livenessStatus).toBe("passed");
    expect(pass.body.confidence).toBe(92.4);
  });

  it("enforces device biometric security (rejects raw templates, supports unsupported fallback & step-up ballot token)", async () => {
    const app1 = await registerFreshApplicant("401");

    // Reject raw fingerprint image transmission (strict privacy rule)
    const rawReject = await request(app)
      .post("/api/v1/kyc/biometric/enroll")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({
        available: true,
        enabled: true,
        method: "fingerprint",
        platform: "android",
        localAuthVerified: true,
        fingerprintImage: "base64-raw-print-forbidden",
      });
    expect(rawReject.status).toBe(400);
    expect(rawReject.body.error).toBe("RAW_BIOMETRIC_FORBIDDEN");

    // Unsupported biometric hardware -> not_available cleanly
    const noHw = await request(app)
      .post("/api/v1/kyc/biometric/enroll")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ available: false, enabled: false, method: "none", platform: "windows" });
    expect(noHw.status).toBe(200);
    expect(noHw.body.biometricStatus).toBe("not_available");

    // Supported device biometric enrollment -> enabled
    const enrolled = await request(app)
      .post("/api/v1/kyc/biometric/enroll")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({
        available: true,
        enabled: true,
        method: "fingerprint",
        platform: "android",
        localAuthVerified: true,
      });
    expect(enrolled.status).toBe(200);
    expect(enrolled.body.biometricStatus).toBe("enabled");

    // Step-up token issued for sensitive ballot confirmation
    const stepUp = await request(app)
      .post("/api/v1/kyc/biometric/confirm-action")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ method: "fingerprint", authenticated: true });
    expect(stepUp.status).toBe(200);
    expect(stepUp.body.stepUpToken).toBeTruthy();
  });

  it("enforces Admin KYC governance, RBAC, IDOR document protection, CNIC unmask audit, approval guardrails & zero ballot exposure", async () => {
    const adminToken = await login("admin@votex.civic", "Admin@Votex2026!");
    const voter1Token = await login("voter1@votex.civic", "Voter@Votex2026!");
    const app1 = await registerFreshApplicant("501");

    // 1. Ordinary voter CANNOT access Admin KYC endpoints (403)
    const unauthAdmin = await request(app)
      .get("/api/v1/admin/kyc/overview")
      .set("Authorization", `Bearer ${voter1Token}`);
    expect(unauthAdmin.status).toBe(403);

    // 2. Admin CANNOT manually edit provider scores (403)
    const tamper = await request(app)
      .patch(`/api/v1/admin/kyc/applications/${app1.userId}/provider-results`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ faceStatus: "passed" });
    expect(tamper.status).toBe(403);
    expect(tamper.body.error).toBe("PROVIDER_RESULTS_IMMUTABLE");

    // 3. Admin CANNOT approve before mandatory Mobile + Email verification (422)
    const prematureApprove = await request(app)
      .post(`/api/v1/admin/kyc/applications/${app1.userId}/decision`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ action: "approve" });
    expect(prematureApprove.status).toBe(422);
    expect(prematureApprove.body.error).toBe("MANDATORY_VERIFICATION_INCOMPLETE");

    // 4. Unapproved applicant CANNOT authorize a ballot (403)
    const activeElection = Array.from(store.elections.values())[0];
    const blockedVote = await request(app)
      .post(`/api/v1/elections/${activeElection.id}/authorize-vote`)
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ walletAddress: app1.wallet, chainId: 11155111 });
    expect(blockedVote.status).toBe(403);

    // 5. Complete consent + CNIC document upload -> verify cross-applicant IDOR protection (403)
    await request(app)
      .post("/api/v1/kyc/consent")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ accepted: true });
    const docUpload = await request(app)
      .post("/api/v1/kyc/cnic/submit")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ cnic: app1.cnic, cnicFrontBase64: VALID_JPEG_B64 });
    const frontDocId = docUpload.body.frontDocumentId as string;

    // Another voter tries to access applicant 1's private CNIC document -> 403!
    const idorAttempt = await request(app)
      .get(`/api/v1/kyc/documents/${frontDocId}`)
      .set("Authorization", `Bearer ${voter1Token}`);
    expect(idorAttempt.status).toBe(403);
    expect(idorAttempt.body.error).toBe("FORBIDDEN_DOCUMENT_ACCESS");

    // Admin without short-lived signed accessToken -> 403!
    const unsignedAdmin = await request(app)
      .get(`/api/v1/kyc/documents/${frontDocId}`)
      .set("Authorization", `Bearer ${adminToken}`);
    expect(unsignedAdmin.status).toBe(403);

    // Admin inspects dossier -> gets short-lived signedUrl -> accesses private document -> logged!
    const dossier = await request(app)
      .get(`/api/v1/admin/kyc/applications/${app1.userId}`)
      .set("Authorization", `Bearer ${adminToken}`);
    expect(dossier.status).toBe(200);
    expect(dossier.body.applicant.cnicMasked).toContain("*****");
    expect(JSON.stringify(dossier.body)).not.toContain("encryptedBallot");
    expect(JSON.stringify(dossier.body)).not.toContain("candidateId");
    const signedUrl = dossier.body.documents[0].signedUrl as string;

    const signedDocFetch = await request(app)
      .get(signedUrl)
      .set("Authorization", `Bearer ${adminToken}`);
    expect(signedDocFetch.status).toBe(200);
    expect(signedDocFetch.headers["content-type"]).toBe("image/jpeg");

    // 6. Controlled full CNIC unmask requires justification reason & logs audit event
    const noReasonUnmask = await request(app)
      .post(`/api/v1/admin/kyc/applications/${app1.userId}/unmask-cnic`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ reason: "hi" });
    expect(noReasonUnmask.status).toBe(400);

    const unmaskOk = await request(app)
      .post(`/api/v1/admin/kyc/applications/${app1.userId}/unmask-cnic`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ reason: "Cross-checking CNIC front image digits during manual KYC review" });
    expect(unmaskOk.status).toBe(200);
    expect(unmaskOk.body.fullCnic).toBe(app1.cnic);

    // 7. Complete mobile & email verification, then test Request Additional Docs, Reject with mandatory reason, and Approve
    const smsSend = await request(app)
      .post("/api/v1/kyc/mobile/send-otp")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ phone: "+923015551501" });
    await request(app)
      .post("/api/v1/kyc/mobile/verify-otp")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ code: smsSend.body.sandboxOtpPreview });

    const emailSend = await request(app)
      .post("/api/v1/kyc/email/send-otp")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({});
    await request(app)
      .post("/api/v1/kyc/email/verify")
      .set("Authorization", `Bearer ${app1.token}`)
      .send({ code: emailSend.body.sandboxOtpPreview });

    // Reject without reason -> 400
    const rejectNoReason = await request(app)
      .post(`/api/v1/admin/kyc/applications/${app1.userId}/decision`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ action: "reject", reason: "" });
    expect(rejectNoReason.status).toBe(400);

    // Request additional documents with mandatory reason -> REVERIFICATION_REQUIRED
    const reqDocs = await request(app)
      .post(`/api/v1/admin/kyc/applications/${app1.userId}/decision`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ action: "request_documents", reason: "CNIC back image slightly blurred; please re-upload." });
    expect(reqDocs.status).toBe(200);
    expect(reqDocs.body.state).toBe("REVERIFICATION_REQUIRED");

    // Admin approves eligible applicant -> APPROVED + 1 EVT issued + immutable audit trail
    const approveOk = await request(app)
      .post(`/api/v1/admin/kyc/applications/${app1.userId}/decision`)
      .set("Authorization", `Bearer ${adminToken}`)
      .send({ action: "approve", reason: "All manual KYC checks verified." });
    expect(approveOk.status).toBe(200);
    expect(approveOk.body.state).toBe("APPROVED");

    const auditTrail = await request(app)
      .get("/api/v1/admin/kyc/audit-trail")
      .set("Authorization", `Bearer ${adminToken}`);
    expect(auditTrail.status).toBe(200);
    expect(auditTrail.body.total).toBeGreaterThanOrEqual(4);
  });
});
