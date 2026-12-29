# VOTEX — Enterprise Admin KYC Workflow & Governance Specification

## 1. Authorized Access & Least-Privilege Controls
- All Admin KYC endpoints under `/api/v1/admin/kyc/*` enforce JWT authentication + `requireRole("admin")`.
- General list endpoints (`/api/v1/admin/kyc/applications`) **mask both CNIC (`*****-***04-4`) and mobile numbers (`+92 300 **** 0104`)**.
- Full CNIC inspection requires an explicit `POST /api/v1/admin/kyc/applications/:userId/unmask-cnic` call with a mandatory justification reason (min 8 chars), generating an immutable `SENSITIVE_CNIC_UNMASKED` audit entry.
- Private identity documents are never exposed via public URLs; the dossier endpoint issues 5-minute HMAC-signed tokens bound to the requesting admin's `userId`, and every document fetch appends a `view_document` review record.

## 2. Tamper-Resistance & Backend Guardrails
- **Immutable Provider Evidence**: `PATCH /api/v1/admin/kyc/applications/:userId/provider-results` is explicitly blocked (`403 PROVIDER_RESULTS_IMMUTABLE`). Admins can never overwrite provider face confidence, liveness scores, or official CNIC verification results.
- **Approval Guardrails**: `POST /api/v1/admin/kyc/applications/:userId/decision` with `action: "approve"` is rejected (`422`) if:
  1. Mandatory Mobile OTP or Email verification is incomplete, OR
  2. Live Face Verification or Anti-Spoofing Liveness explicitly failed.
- **Mandatory Justification Reasons**: `reject`, `request_documents`, `request_reverification`, `flag`, and `suspend` require a documented reason (`>= 5` chars).

## 3. Supported Admin KYC Decisions
| Action | State Transition | Voter Effect & Notification |
|---|---|---|
| `approve` | `-> APPROVED` | Marks voter verified, mints 1.0 EVT right, grants eligibility on open elections, notifies voter |
| `reject` | `-> REJECTED` | Blocks voting eligibility, revokes EVT pass, sends rejection reason notification |
| `request_documents` | `-> REVERIFICATION_REQUIRED` | Flags `additionalDocsRequested=true`, notifies voter to upload clearer/additional documents |
| `request_reverification` | `-> REVERIFICATION_REQUIRED` | Resets targeted factors (`face`/`cnic`) to `pending`, prompts voter to re-verify |
| `flag` / `unflag` | Preserves state (`isFlagged=true/false`) | Highlights suspicious application in Admin KYC queue |
| `suspend` | `-> SUSPENDED` | Suspends account (`status=suspended`), revokes voting rights pending investigation |
| `add_note` | Preserves state | Appends immutable internal reviewer note to `kyc_admin_reviews` |

## 4. Strict Ballot Privacy Separation
Admin KYC dossiers, metrics, search results, and audit logs have **zero database relationship** with `ballot_metadata`. An Election Commission officer can verify every applicant's identity evidence while remaining mathematically incapable of seeing who any voter voted for.
