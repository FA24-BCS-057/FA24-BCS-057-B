# VOTEX — Enterprise Multi-Layer Identity Verification Architecture

## 1. Architectural Principle: Identity-Ballot Firewall

VOTEX implements strict four-layer isolation so that enterprise KYC identity verification **never weakens cryptographic ballot secrecy**:

1. **Layer 1 — Identity & KYC Vault (`kyc_verifications`, `kyc_documents`, `kyc_otp_challenges`, `kyc_verification_attempts`, `kyc_admin_reviews`)**:
   - Stores masked identifiers, blind-indexed CNIC/mobile hashes (HMAC-SHA256 with server-only pepper), AES-256-GCM encrypted CNIC numbers and private document images, and provider verification references.
   - **ZERO foreign keys, joins, or links** to `ballot_metadata`, `election_candidates`, or individual votes.
   - **ZERO raw fingerprint images or biometric templates** are ever collected, transmitted, or persisted.
2. **Layer 2 — Voter Eligibility & Authorization (`voter_eligibility`, `voting_authorizations`)**:
   - Only applicants reaching `APPROVED` via backend-enforced KYC rules receive eligibility and a single-use 1.0 EVT voting pass.
3. **Layer 3 — Anonymous Sealed Ballot Pool (`ballot_metadata`)**:
   - X25519 ECIES + AES-256-GCM encrypted ballots sealed to the election's 2-of-3 Trustee threshold key. Contains zero `user_id`, zero `wallet_address`, and zero plaintext candidate IDs.
4. **Layer 4 — Threshold Tally & Certification (`trustee_tally_approvals`, `election_results`)**:
   - Requires 2 of 3 independent non-admin Trustees (`T1 != T2 != T3`, `Admin != Trustee`) plus Academic Test Mode anonymity floors (`minEligibleVoters >= 3`, `minSubmittedBallots >= 3`) and `DECLARE_VOID` tie deadlock enforcement.

---

## 2. Backend-Enforced 12-State Verification State Machine

```mermaid
stateDiagram-v2
    [*] --> NOT_STARTED
    NOT_STARTED --> MOBILE_PENDING: Account Registered
    MOBILE_PENDING --> EMAIL_PENDING: SMS OTP Verified
    EMAIL_PENDING --> IDENTITY_DOCUMENT_PENDING: Email OTP/Link Verified
    IDENTITY_DOCUMENT_PENDING --> FACE_VERIFICATION_PENDING: CNIC Docs Uploaded
    FACE_VERIFICATION_PENDING --> BIOMETRIC_SETUP_PENDING: Face/Liveness Evaluated
    BIOMETRIC_SETUP_PENDING --> OFFICIAL_VERIFICATION_PENDING: Device Biometrics Checked
    OFFICIAL_VERIFICATION_PENDING --> MANUAL_REVIEW: Official ID Checked / Unconfigured
    BIOMETRIC_SETUP_PENDING --> MANUAL_REVIEW: Manual Review Required
    MANUAL_REVIEW --> APPROVED: Authorized Admin Approve (Guardrails Met)
    MANUAL_REVIEW --> REJECTED: Admin Reject (Mandatory Reason)
    MANUAL_REVIEW --> REVERIFICATION_REQUIRED: Admin Request Docs / Re-Verify
    MANUAL_REVIEW --> SUSPENDED: Admin Suspend Investigation
    REVERIFICATION_REQUIRED --> MANUAL_REVIEW: Applicant Resubmits Evidence
```

### Independent Per-Factor Status Tracking
- **Mobile Number**: `pending` | `verified` | `failed` (E.164 normalization, 60s resend cooldown, 10-min expiry, 5-attempt brute-force lockout, duplicate verified mobile block)
- **Email Address**: `pending` | `verified` | `failed` (6-digit OTP + secure token link, expiry, attempt cap, email-change re-verification)
- **CNIC Identity**: `pending` | `format_validated` | `document_submitted` | `manual_review` | `official_verified` | `failed` (format check NEVER sets `official_verified`)
- **Facial Verification**: `pending` | `passed` | `failed` | `manual_review` | `provider_unconfigured`
- **Liveness Detection**: `pending` | `passed` | `failed` | `manual_review` | `provider_unconfigured`
- **Device Biometrics**: `not_enrolled` | `enabled` | `not_available` (Android `BiometricPrompt`, iOS `LAContext`, Windows fallback; strictly distinct from official NADRA fingerprint matching)
- **Admin Approval**: `under_review` | `approved` | `rejected` | `reverification_required` | `suspended`

---

## 3. Data Protection, Consent, Retention & Deletion Policy

- **Explicit Consent**: Recorded in `POST /api/v1/kyc/consent` with timestamp and policy version before any document or facial capture is accepted.
- **Document Security**: Strict magic-byte signature validation (`JPEG`/`PNG`/`WebP`), 5 MB size cap, AES-256-GCM encryption at rest, private non-public Supabase bucket (`kyc-documents-private`), and 5-minute HMAC-signed access tokens bound to `(docId, requesterUserId)`.
- **Biometric Minimization**: Ephemeral live selfies are immediately purged (`deletedAt` stamped and encrypted envelope zeroed) upon successful provider-side match, or automatically expired within `KYC_SELFIE_RETENTION_HOURS` (default 24h). Identity documents carry an explicit retention expiry (`KYC_DOC_RETENTION_DAYS`, default 90d).
- **Zero PII on Blockchain**: Neither CNIC numbers, mobile numbers, emails, documents, nor facial metrics are ever written to Ethereum Sepolia.
