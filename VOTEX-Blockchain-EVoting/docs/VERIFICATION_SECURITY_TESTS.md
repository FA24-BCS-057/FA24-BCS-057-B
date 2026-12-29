# VOTEX — Verification Security & Privacy Test Matrix

All automated backend verification & security tests reside in `backend/src/__tests__/kyc.test.ts` and `backend/src/__tests__/api.test.ts`, and Flutter UI/biometric tests reside in `mobile/test/kyc_widget_test.dart` and `mobile/test/widget_test.dart`.

| # | Required Test Scenario | Automated Test Coverage | Verified Result |
|---|---|---|---|
| 1 | Correct mobile OTP | `kyc.test.ts` — SMS OTP verify transitions state `MOBILE_PENDING -> EMAIL_PENDING` | **PASSED** |
| 2 | Incorrect mobile OTP | `kyc.test.ts` — Returns `400 INVALID_OTP` and decrements remaining attempts | **PASSED** |
| 3 | Expired mobile OTP | `kyc.test.ts` — Expired timestamp returns `400 OTP_EXPIRED` | **PASSED** |
| 4 | Reused OTP (replay attack) | `kyc.test.ts` — Consumed OTP returns `400 OTP_ALREADY_USED` | **PASSED** |
| 5 | Resend cooldown | `kyc.test.ts` — Immediate resend blocked with `429 OTP_RESEND_COOLDOWN` | **PASSED** |
| 6 | OTP brute-force protection | `kyc.test.ts` — 5th bad attempt locks challenge with `429 OTP_LOCKED_BRUTE_FORCE` | **PASSED** |
| 7 | Successful email verification | `kyc.test.ts` — Valid link token & OTP mark `emailStatus=verified` | **PASSED** |
| 8 | Invalid email verification token | `kyc.test.ts` — Returns `400 INVALID_EMAIL_TOKEN` | **PASSED** |
| 9 | Expired email link | `kyc.test.ts` — Returns `400 TOKEN_EXPIRED` | **PASSED** |
| 10 | Face verification pass (provider) | `kyc.test.ts` — Mocked Face++ HTTP response (`92.4%` match, `95.1%` liveness) passes & purges ephemeral selfie | **PASSED** |
| 11 | Face mismatch | `kyc.test.ts` — Mocked Face++ score `41.2%` marks `faceStatus=failed` | **PASSED** |
| 12 | Failed liveness detection | `kyc.test.ts` — `spoof_detected=true` & gallery upload rejected (`livenessStatus=failed`) | **PASSED** |
| 13 | Camera permission denied | Native Android `MainActivity.kt` returns `CAMERA_PERMISSION_DENIED`; Flutter displays clear error & retry | **IMPLEMENTED (Device Runtime Required)** |
| 14 | Unsupported biometric hardware | `kyc.test.ts` + `kyc_widget_test.dart` — Reports `not_available` & password/OTP fallback cleanly | **PASSED** |
| 15 | Supported-device biometric auth | `kyc.test.ts` (`/biometric/enroll` + `/confirm-action`) + native Android `BiometricPrompt` / iOS `LAContext` | **PASSED (API) / Device Hardware Test Required** |
| 16 | Biometric authentication failure / raw template rejection | `kyc.test.ts` — Rejects raw fingerprint payloads (`400 RAW_BIOMETRIC_FORBIDDEN`); Flutter cancels ballot submit on failed auth | **PASSED** |
| 17 | CNIC format validation failure | `kyc.test.ts` — Malformed CNIC returns `400 INVALID_CNIC_FORMAT` & logs attempt | **PASSED** |
| 18 | Official identity provider unavailable | `kyc.test.ts` — Unconfigured NADRA marks `cnicStatus=manual_review` (NEVER `official_verified`) | **PASSED** |
| 19 | Duplicate registration / duplicate mobile | `api.test.ts` (`409 DUPLICATE_CNIC`) + `kyc.test.ts` (`409 DUPLICATE_VERIFIED_MOBILE`) | **PASSED** |
| 20 | Admin approval | `kyc.test.ts` — Guardrails block premature approval (`422`), allow eligible approval (`APPROVED` + 1 EVT) | **PASSED** |
| 21 | Admin rejection with mandatory reason | `kyc.test.ts` — Empty reason rejected (`400`); valid reason sets `REJECTED` & logs audit | **PASSED** |
| 22 | Additional verification / docs request | `kyc.test.ts` — `request_documents` sets `REVERIFICATION_REQUIRED` & notifies voter | **PASSED** |
| 23 | Unauthorized admin access | `kyc.test.ts` + `api.test.ts` — Voter accessing `/api/v1/admin/kyc/overview` blocked (`403`) | **PASSED** |
| 24 | Access to another applicant's private docs | `kyc.test.ts` — Cross-applicant IDOR returns `403 FORBIDDEN_DOCUMENT_ACCESS`; unsigned admin URL returns `403` | **PASSED** |
| 25 | Attempt to expose individual ballot info | `kyc.test.ts` + `api.test.ts` — Admin KYC dossier & responses verified free of `encryptedBallot`/`candidateId` | **PASSED** |
| 26 | Attempt to vote without approval | `kyc.test.ts` — Unapproved voter blocked from `/authorize-vote` (`403`) | **PASSED** |
| 27 | Attempt to submit a second vote | `api.test.ts` — Consumed token replay & duplicate vote blocked (`409`) | **PASSED** |
| 28 | Verification provider timeout | `kyc.test.ts` — Mocked `AbortError` timeout gracefully routes face check to `manual_review` | **PASSED** |
| 29 | Network disconnection & recovery | Flutter `KycVerificationCenterScreen` & `AdminKycCenterView` render offline error state with working Retry button | **PASSED** |
| 30 | Audit history verification | `kyc.test.ts` — Verifies immutable review history (`unmask_cnic`, `view_document`, `request_documents`, `approve`) | **PASSED** |
