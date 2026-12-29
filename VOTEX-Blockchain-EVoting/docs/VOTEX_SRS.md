# Software Requirements Specification (SRS)
## VOTEX — The Future of Digital Democracy
### Cross-Platform (Android • iOS • Windows • Web) Privacy-Preserving Blockchain E-Voting & Enterprise KYC Platform

| Document Control Field | Specification |
|---|---|
| **Project Name** | VOTEX — The Future of Digital Democracy |
| **Document Standard** | IEEE Std 830-1998 Software Requirements Specification |
| **Version & Date** | v3.0 (Production Release & Enterprise KYC Edition) — December 29, 2026 |
| **Target Platforms** | Android Mobile (Release APK `48.3 MB`), iOS Mobile (Xcode Configured), Windows Desktop & Production Web (Vercel) |
| **Frontend Framework** | Flutter 3.24+ (Dart 3.5+, Material 3, Riverpod, Luxury Obsidian Dark Design System, Zero-Overflow Verified) |
| **Backend & Persistence** | Node.js + Express + TypeScript REST API v1 • Atomic Local Persistent DB + Supabase PostgreSQL (22 Tables, RLS & Triggers) |
| **Email & Verification Engine** | Live Resend REST API + Google Gmail SMTP/OAuth2 Automatic Failover • Twilio/Vonage SMS • Face++ Liveness • Native OS Biometrics |
| **Blockchain Architecture** | Ethereum Sepolia Testnet (`Chain ID: 11155111`) — Solidity 0.8.28 UUPS Proxy (`VotexElectionSystem`) + Soulbound `VotexToken` (EVT) |
| **Cryptographic Privacy** | X25519 ECIES + AES-256-GCM Sealed Ballots • GF(256) 2-of-3 Shamir Secret Sharing • AES-256-GCM Encrypted CNIC & Private KYC Vault |
| **Reference Audit (Read-Only)** | Synthesized from `C:\Projects\Voting` (Approved SRS UUPS + EVT) & `C:\Projects\E Voting` (Privacy & Deadlock Invariants); neither modified |

---

## 1. Introduction

### 1.1 Purpose
This Software Requirements Specification (SRS) formally specifies the functional, security, cryptographic, database, API, multi-layer identity verification, and cross-platform UI/UX requirements for **VOTEX — The Future of Digital Democracy**. VOTEX eliminates ballot stuffing, duplicate voting, single-administrator tally manipulation, identity fraud, and voter coercion by combining:
1. **Ethereum Sepolia UUPS Upgradeable Smart Contracts** with soulbound single-use E-Voting Tokens (`EVT`);
2. **End-to-End Cryptographic Ballot Secrecy** via X25519 ECIES encryption and **GF(256) 2-of-3 Independent Trustee Shamir Secret Sharing**;
3. **Enterprise Multi-Layer Citizen KYC & Native Hardware Biometrics** strictly firewalled from anonymous ballot records; and
4. **Live Dual-Provider Email Verification** powered by **Resend REST API + Google Gmail SMTP/OAuth2 failover**.

### 1.2 Scope
VOTEX is delivered as a complete, independent, production-ready multi-tier platform inside `C:\Users\premier\Desktop\mad project`:
- **Three-Platform Flutter Application (`mobile/`)**: Single shared codebase delivering a luxury Obsidian/Violet/Cyan dark interface with zero RenderFlex overflows across narrow Android phones (`360x780`), standard smartphones (`412x915`), and Windows Desktop/Web (`1280x820`).
- **Three Role-Separated Governance Portals**: Citizen Voter Portal, Election Commission Admin Portal (with Enterprise Admin KYC Center), and Independent Trustee Console (3 separate non-admin Trustees).
- **Backend REST API v1 (`backend/`)**: Express + TypeScript with JWT authentication, RBAC, Zod validation, rate limiting, Swagger OpenAPI 3.0 docs (`/api/v1/docs`), dual Resend+Gmail email engine, 12-state KYC verification engine, ECIES/Shamir threshold cryptography, Ethereum Sepolia `ethers.js v6` gateway, and persistent database storage (`backend/data/votex_db.json` locally + Supabase PostgreSQL in production).
- **Relational PostgreSQL Schema (`database/migrations/001..005_*.sql`)**: 22 normalized tables with strict privacy separation (`ballot_metadata` stores zero voter or plaintext candidate identifiers), Row Level Security (RLS), immutability triggers, and private storage buckets.
- **Solidity Smart Contracts (`contracts/`)**: `VotexElectionSystem.sol` (UUPS Proxy) and `VotexToken.sol` (Soulbound Burnable ERC-20 EVT), verified by Hardhat automated tests.

### 1.3 Definitions, Acronyms & Abbreviations
| Term | Definition |
|---|---|
| **CNIC** | Computerized National Identity Card (13-digit Pakistan citizen identifier `XXXXX-XXXXXXX-X`) |
| **ECIES** | Elliptic Curve Integrated Encryption Scheme (X25519 + HKDF-SHA256 + AES-256-GCM) |
| **EVT** | E-Voting Token — soulbound, non-transferable ERC-20 voting right minted upon approval (1.0 EVT) and burned upon ballot cast |
| **KYC** | Know Your Customer — VOTEX's 7-factor multi-layer citizen identity verification workflow |
| **RLS** | PostgreSQL Row Level Security enforcing per-user and per-role database access boundaries |
| **Shamir 2-of-3** | Threshold secret sharing over GF(256) requiring any 2 of 3 independent Trustees to reconstruct the election decryption key |
| **UUPS** | Universal Upgradeable Proxy Standard (ERC-1822 / OpenZeppelin v5) |

---

## 2. Overall Description

### 2.1 User Classes & Constitutional Separation of Duties
| User Role | Capabilities & Responsibilities | Strictly Enforced Prohibitions |
|---|---|---|
| **Citizen Voter (`voter`)** | Registers account; completes real Email OTP, Mobile OTP, encrypted CNIC upload, live facial check, and optional device biometric lock; views active/upcoming/completed elections & candidate profiles; self-nominates as a candidate; casts 1 private ECIES-sealed ballot per round; receives a candidate-free confirmation; views certified results. | Cannot vote without Admin KYC approval; cannot vote twice in the same round; cannot vote in an election where they are a candidate; cannot view other applicants' private KYC documents. |
| **Election Commission Admin (`admin`)** | Monitors live KPI command center & participation spline analytics; searches/filters voter roll; inspects masked KYC evidence dossiers & encrypted ID documents via short-lived signed tokens; performs audited CNIC unmasking; approves/rejects/flags/suspends/requests re-verification; manages candidates (max 8/round) & elections; closes voting windows & launches runoff rounds; reviews immutable hash-chained audit logs. | **Cannot vote**, **cannot hold any Trustee slot**, **cannot manually edit provider face/liveness/CNIC scores (`403 PROVIDER_RESULTS_IMMUTABLE`)**, **cannot approve applicants with unverified email/mobile or failed liveness (`422`)**, and **can NEVER inspect any individual voter's ballot selection**. |
| **Independent Trustee (`trustee`, 3 distinct accounts `T1 != T2 != T3`)** | Holds one Shamir 2-of-3 decryption share per election; reviews closed elections; verifies Academic Test Mode turnout gate (`>= 3` submitted ballots); submits cryptographic tally certification signature; finalizes low-turnout void (`VOID_INSUFFICIENT_TURNOUT`). | **No single Trustee can decrypt or publish results alone**; cannot access Admin voter/KYC management; cannot vote; strictly separate from Admin (`Admin != T1 != T2 != T3`). |

### 2.2 Platform-Adaptive Design Identity
- **Color Architecture**: Deep Obsidian (`#080B16`), Midnight Blue (`#0C1224`), Dark Navy (`#141D35`), Deep Indigo (`#1C2345`), Elevated Slate (`#252D49`), accented by Electric Violet (`#9B6BFF`), Neon Cyan (`#36D9F5`), Royal Blue (`#5278FF`), Emerald (`#26D6A0`), and Champagne Gold (`#E8C47A`).
- **Mobile Experience (Android & iOS, `< 860px`)**: Custom floating obsidian capsule dock (`_MobileFloatingDock`), touch-friendly stacked cards, native Android `BiometricPrompt` / iOS `LAContext`, and native front/rear camera intents.
- **Desktop Experience (Windows & Web, `>= 860px`)**: Expandable/collapsible floating glass sidebar with grouped sections (`COMMAND`, `OPERATIONS`, `GOVERNANCE`), keyboard shortcuts (`Ctrl+1..5`, `Ctrl+R`), multi-column KPI grids, interactive Bezier spline charts, and luxury dark `DataTable` views.
- **Citizen-Friendly Clean UI Rule**: Ordinary voter and trustee interfaces never display raw transaction hashes, commitment hex strings, block numbers, gas metrics, or internal database IDs.

---

## 3. Functional Requirements

| ID | Module | Requirement Specification | Enforcement Layer |
|---|---|---|---|
| **FR-01** | Authentication | Secure registration, bcrypt password hashing, JWT login, forgot/reset password, session restoration with startup timeout protection, and secure logout. | Flutter + Backend JWT + DB |
| **FR-02** | Live Email OTP | Real 6-digit SHA-256 hashed Email OTP dispatched via **Resend REST API** with automatic failover to **Google Gmail SMTP / OAuth2**, 10-min expiry, 60-sec resend cooldown, hourly cap, and anti-replay protection. | Backend Email Engine + Flutter OTP Screen |
| **FR-03** | Mobile SMS OTP | E.164 & Pakistan (`+92`) mobile validation, Twilio/Vonage SMS adapter, 60-sec cooldown, 5-attempt brute-force lockout, single-use anti-replay, and duplicate verified mobile block (`409`). | Backend KYC Engine + Flutter KYC Center |
| **FR-04** | Multi-Layer KYC State Machine | Backend-enforced 12-state machine (`NOT_STARTED` -> `MOBILE_PENDING` -> `EMAIL_PENDING` -> `IDENTITY_DOCUMENT_PENDING` -> `FACE_VERIFICATION_PENDING` -> `BIOMETRIC_SETUP_PENDING` -> `OFFICIAL_VERIFICATION_PENDING` -> `MANUAL_REVIEW` -> `APPROVED` / `REJECTED` / `REVERIFICATION_REQUIRED` / `SUSPENDED`) with explicit privacy consent tracking. | Backend State Machine + PostgreSQL Enum |
| **FR-05** | CNIC & Private Document Vault | 13-digit CNIC validation, AES-256-GCM encryption + HMAC-SHA256 blind index, magic-byte JPEG/PNG/WebP validation (5 MB max), encrypted private storage, 5-min signed access tokens, and honest `LIVE_NADRA` adapter (never fakes `official_verified`). | Backend Crypto + Supabase Private Bucket |
| **FR-06** | Live Facial & Liveness Check | Live front-camera capture (rejects non-live gallery submissions), Face++ Compare/Liveness HTTP adapter with configurable thresholds, automatic escalation of uncertain/unconfigured cases to `MANUAL_REVIEW`, and immediate purge of ephemeral selfies upon match pass. | Android/iOS Camera Channel + Backend Adapter |
| **FR-07** | Device Biometric Lock | Native Android `BiometricPrompt` / iOS `LAContext` Face ID & Touch ID enrollment and step-up ballot confirmation token (`/kyc/biometric/confirm-action`), explicitly rejecting raw fingerprint images (`400 RAW_BIOMETRIC_FORBIDDEN`) with graceful fallback on unsupported devices. | Native Kotlin/Swift Channels + Backend |
| **FR-08** | Enterprise Admin KYC Center | Aggregate KPIs, search by name/ref/masked CNIC, status filters, applicant evidence dossier, controlled full-CNIC unmasking with mandatory justification, immutable provider score lock (`403`), backend approval guardrails (`422`), and immutable admin audit trail. | Admin KYC UI + Backend RBAC + SQL Triggers |
| **FR-09** | Voter Dashboard & Readiness | Scroll-reactive hero banner, animated KPI counters, 3-step Civic Voting Readiness progress tracker, active/upcoming/completed elections, candidate directory, notifications, and candidate-free voting history. | Flutter VoterShell + Backend |
| **FR-10** | Candidate Management & Self-Nomination | Admin creation/review + citizen candidate self-nomination (`POST /api/v1/elections/candidate-apply`), hard limit of **8 approved candidates per round**, and automatic exclusion of candidates from voting in their own election. | SQL Trigger + Backend + Solidity + Flutter |
| **FR-11** | One-Time Voting Authorization | Admin-approved voter requests a 5-minute single-use wallet-bound authorization token validated for Ethereum Sepolia (`Chain ID 11155111`) with nonce & replay protection. | Backend + Solidity `consumedAuthTokens` |
| **FR-12** | Cryptographically Sealed Ballot | Burns 1.0 EVT, seals selection via X25519 ECIES + AES-256-GCM to election's threshold public key, records participation separately from anonymous `ballot_metadata`, and displays a candidate-free, hash-free confirmation screen. | Flutter Voting Booth + Backend ECIES + Solidity |
| **FR-13** | Academic Test Mode Anonymity Gates | Enforces separate floors: `minEligibleVoters >= 3` before election activation AND `minSubmittedBallots >= 3` before tally decryption (otherwise `VOID_INSUFFICIENT_TURNOUT`). | SQL + Backend + Solidity |
| **FR-14** | 2-of-3 Trustee Threshold Tally | 3 separate non-admin Trustees review closed elections and submit cryptographic approvals; when quorum reaches 2/3, Lagrange GF(256) reconstructs the election private key in transient RAM, decrypts ballots, verifies commitments, zero-fills RAM, and certifies results. | Trustee Console + Backend Shamir + Solidity |
| **FR-15** | Runoff & `DECLARE_VOID` Policy | Automatic tie detection advances tied candidates to a runoff round (re-issuing 1 EVT); if the final allowed runoff round ties, the system executes irreversible `DECLARE_VOID` (`VOID_DEADLOCK_TIE`). | Backend + Solidity |
| **FR-16** | Persistent Database Storage | Atomic disk persistence (`backend/data/votex_db.json`) on every write locally + full Supabase PostgreSQL schema/RLS cloud sync when Supabase credentials are configured. | Backend `VotexDataStore` + Supabase SQL |

---

## 4. Non-Functional Requirements

- **NFR-01 — Cryptographic Ballot Secrecy**: Zero link exists between `kyc_verifications`/`voter_profiles`/`voter_participation` and `ballot_metadata`. Neither Administrators nor individual Trustees can determine how any citizen voted.
- **NFR-02 — Tamper-Evident Auditability**: Every administrative, KYC, and election action appends to a SHA-256 hash-chained `audit_logs` ledger and immutable `kyc_admin_reviews` table.
- **NFR-03 — Zero-Overflow Multi-Viewport Responsiveness**: Verified across `360x780` (compact Android), `412x915` (standard Android/iOS), and `1280x820` (Windows Desktop/Web) with **0 RenderFlex pixel overflows**.
- **NFR-04 — Credential Hygiene & Production Safety**: Zero API keys, SMTP passwords, private keys, or `SUPABASE_SERVICE_ROLE_KEY` in Flutter code or Git commits (`.gitignore` protected); production mode (`NODE_ENV=production`) strictly refuses to simulate OTP delivery when unconfigured.
- **NFR-05 — Performance & Motion Accessibility**: Scroll animations (`VotexScrollReveal`, `VotexAmbientBackdrop`) run inside `RepaintBoundary`, trigger once on viewport entry, and honor OS `disableAnimations` reduced-motion preferences.

---

## 5. System Architecture, Data Flow (DFD), UML & Database Diagrams

### 5.1 Data Flow Diagram — Level 0 (Context Diagram)

```mermaid
flowchart LR
    VOTER["Citizen Voter\n(Android / iOS / Web / Desktop)"]
    ADMIN["Election Commission Admin\n(Enterprise KYC & Governance)"]
    TRUSTEE["3 Independent Trustees\n(2-of-3 Quorum)"]
    EMAIL["Resend API & Google Gmail\nTransactional Email Engine"]
    KYCAPI["SMS, Face++ Liveness &\nOfficial NADRA Adapters"]
    SEPOLIA["Ethereum Sepolia\nUUPS + EVT Smart Contracts"]

    VOTEX(("VOTEX\nPrivacy-Preserving\nBlockchain E-Voting"))

    VOTER -->|"Registration, KYC Docs, Live Selfie,\nBiometric Step-Up, Sealed Ballot"| VOTEX
    VOTEX -->|"Verification Progress, 1 EVT Pass,\nCandidate-Free Receipt, Results"| VOTER

    ADMIN -->|"KYC Decisions, Candidate Approvals,\nElection Schedule & Runoffs"| VOTEX
    VOTEX -->|"KPIs, Masked KYC Dossiers & Audit Logs\n(ZERO Ballot Access)"| ADMIN

    TRUSTEE -->|"2-of-3 Shamir Shares &\nSigned Tally Approvals"| VOTEX
    VOTEX -->|"Pending Quorum Queue &\nCertification Proofs"| TRUSTEE

    VOTEX -->|"HTML OTP & Security Alerts"| EMAIL
    VOTEX <-->|"SMS OTP, Liveness & ID Checks"| KYCAPI
    VOTEX <-->|"EVT Mint/Burn, Sealed Commitments,\nCertified Tally Root"| SEPOLIA
```

### 5.2 Data Flow Diagram — Level 1 (Identity Firewall & Secret Ballot Pipeline)

```mermaid
flowchart TD
    U["Citizen Applicant"] -->|"1. Register & Consent"| P1["1.0 Multi-Layer KYC Engine\n(Email/SMS OTP, AES-256 CNIC,\nLive Face, OS Biometrics)"]
    P1 --> D1[("D1: kyc_verifications,\nkyc_documents, voter_profiles")]
    ADM["Admin KYC Officer"] -->|"2. Inspect Evidence & Approve\n(Guardrails Enforced)"| P2["2.0 Eligibility & 1.0 EVT Mint"]
    D1 --> P2
    P2 --> D2[("D2: voter_eligibility\n& EVT Balance")]

    U -->|"3. Request Voting Session\n(Chain 11155111)"| P3["3.0 One-Time Auth\n& Biometric Step-Up Issuer"]
    D2 --> P3
    P3 --> D3[("D3: voting_authorizations\n(5-min Single-Use)")]

    U -->|"4. Cast Choice + Auth + Biometric Token"| P4["4.0 ECIES Ballot Sealer\n(X25519 + AES-256-GCM)\n& Burn 1.0 EVT"]
    D3 --> P4
    P4 -->|"Participation Only (No Choice)"| D4[("D4: voter_participation")]
    P4 -->|"Ciphertext Only (No Voter ID)"| D5[("D5: ballot_metadata")]
    P4 -->|"Commitment Only"| BC["Ethereum Sepolia\nVotexElectionSystem"]

    T["2 of 3 Trustees"] -->|"5. Sign & Submit\nShamir Shares"| P5["5.0 Threshold Tally Engine\n(Turnout >= 3 Gate +\nLagrange GF(256) RAM Decrypt)"]
    D5 --> P5
    P5 -->|"Winner / Runoff / DECLARE_VOID"| D6[("D6: election_results\n& Hash-Chained Audit Ledger")]
```

### 5.3 UML Use Case Diagram

```mermaid
flowchart LR
    subgraph Actors
        V(["Citizen Voter"])
        A(["Election Admin"])
        T(["Independent Trustee (x3)"])
    end

    subgraph VOTEX Platform
        UC1["Register & Verify Real Email/SMS OTP"]
        UC2["Complete Multi-Layer KYC & Biometrics"]
        UC3["Browse Elections & Candidate Profiles"]
        UC4["Self-Nominate as Candidate"]
        UC5["Cast Private ECIES-Sealed Ballot"]
        UC6["View Certified Election Results"]
        UC7["Inspect KYC Dossiers & Audited Unmask"]
        UC8["Approve/Reject/Flag/Suspend Voters"]
        UC9["Manage Candidates (Max 8) & Elections"]
        UC10["Close Voting Window & Launch Runoff"]
        UC11["Inspect Hash-Chained Audit Trail"]
        UC12["Submit 2-of-3 Shamir Tally Certification"]
        UC13["Finalize Low-Turnout / Deadlock Void"]
    end

    V --> UC1
    V --> UC2
    V --> UC3
    V --> UC4
    V --> UC5
    V --> UC6

    A --> UC7
    A --> UC8
    A --> UC9
    A --> UC10
    A --> UC11
    A --> UC6

    T --> UC12
    T --> UC13
    T --> UC6
```

### 5.4 UML Sequence Diagram — Biometric-Protected Secret Ballot Casting

```mermaid
sequenceDiagram
    actor Voter as Citizen Voter (Mobile/Web)
    participant App as Flutter App (OS Biometrics)
    participant API as VOTEX Backend API
    participant DB as Persistent DB / Supabase
    participant Chain as Sepolia Smart Contract

    Voter->>App: Tap "Enter Ballot Booth"
    App->>API: POST /elections/:id/authorize-vote (JWT, wallet, chainId=11155111)
    API->>DB: Verify KYC=APPROVED, eligible, not candidate, hasNotVoted, EVT >= 1
    DB-->>API: Eligible
    API-->>App: 5-min Single-Use Authorization Token

    Voter->>App: Select Candidate & Confirm Official Ballot
    App->>App: Invoke Native BiometricPrompt / Face ID (or Fallback)
    App->>API: POST /kyc/biometric/confirm-action
    API-->>App: 2-min Single-Use biometricStepUpToken

    App->>API: POST /elections/:id/cast-ballot (authToken, stepUpToken, candidateId)
    API->>API: Consume authToken & stepUpToken (anti-replay)
    API->>API: X25519 ECIES + AES-256-GCM encrypt(candidateSlot, salt)
    API->>DB: Burn 1 EVT & Insert voter_participation (NO candidateId)
    API->>DB: Insert anonymous ballot_metadata (NO userId / NO wallet)
    API->>Chain: Anchor sealed ballotCommitment & nullifierHash
    API-->>App: Candidate-Free, Hash-Free Confirmation
    App-->>Voter: Display "Vote Submitted Successfully" (Private)
```

### 5.5 UML Sequence Diagram — 2-of-3 Independent Trustee Threshold Tally

```mermaid
sequenceDiagram
    actor Admin as Election Admin
    actor T1 as Independent Trustee #1
    actor T2 as Independent Trustee #2
    participant API as VOTEX Threshold Engine
    participant DB as Anonymous Ballot Pool
    participant Chain as Sepolia UUPS Proxy

    Admin->>API: POST /admin/elections/:id/close
    API->>DB: Status -> closed_awaiting_tally (Notify all 3 Trustees)

    T1->>API: POST /trustee/elections/:id/approve-tally (Trustee #1 Sign-Off)
    API->>DB: Store Approval #1 (Quorum 1/2 — Still Locked)
    API-->>T1: Quorum 1 of 2 recorded (Results remain locked)

    T2->>API: POST /trustee/elections/:id/approve-tally (Trustee #2 Sign-Off)
    API->>DB: Verify Turnout >= 3 (Academic Test Mode Floor)
    API->>API: Lagrange GF(256) Reconstruct Election X25519 Key in RAM
    API->>DB: Fetch Anonymous ballot_metadata Ciphertexts
    API->>API: Decrypt Ballots, Verify Commitments, Tally Counts, Zero-Fill RAM
    API->>Chain: Publish Certified tallyRootHash & Outcome
    alt Clear Winner
        API->>DB: Status -> finalized (Publish Certified Results)
    else Tie & Rounds Remaining
        API->>DB: Status -> runoff_pending (Advance Tied Candidates Only)
    else Tie on Final Round
        API->>DB: Status -> void_deadlock_tie (DECLARE_VOID)
    end
```

### 5.6 UML State Diagrams — 12-State KYC Machine & Election Lifecycle

```mermaid
stateDiagram-v2
    [*] --> MOBILE_PENDING: Account Registered
    MOBILE_PENDING --> EMAIL_PENDING: SMS OTP Verified
    EMAIL_PENDING --> IDENTITY_DOCUMENT_PENDING: Email OTP Verified
    IDENTITY_DOCUMENT_PENDING --> FACE_VERIFICATION_PENDING: Encrypted CNIC Uploaded
    FACE_VERIFICATION_PENDING --> BIOMETRIC_SETUP_PENDING: Live Face/Liveness Evaluated
    BIOMETRIC_SETUP_PENDING --> MANUAL_REVIEW: Device Biometrics Checked
    MANUAL_REVIEW --> APPROVED: Admin Approves (Guardrails Met)
    MANUAL_REVIEW --> REJECTED: Admin Rejects (Reason Required)
    MANUAL_REVIEW --> REVERIFICATION_REQUIRED: Request Docs / Re-Verify
    MANUAL_REVIEW --> SUSPENDED: Admin Suspends Investigation
    REVERIFICATION_REQUIRED --> MANUAL_REVIEW: Applicant Resubmits
```

```mermaid
stateDiagram-v2
    [*] --> scheduled: Admin Creates Election (<=8 Candidates, >=3 Voters)
    scheduled --> active: Voting Window Opens (1 EVT Issued)
    active --> closed_awaiting_tally: Voting Window Closes
    closed_awaiting_tally --> void_insufficient_turnout: Submitted Ballots < 3
    closed_awaiting_tally --> finalized: 2-of-3 Trustees Certify Clear Winner
    closed_awaiting_tally --> runoff_pending: 2-of-3 Trustees Certify Tie (Round < Max)
    closed_awaiting_tally --> void_deadlock_tie: Tie on Max Runoff Round (DECLARE_VOID)
    runoff_pending --> active: Admin Starts Runoff (Tied Candidates Only, 1 EVT Re-issued)
```

### 5.7 Entity-Relationship Diagram (22 PostgreSQL Tables — Strict Privacy Firewall)

```mermaid
erDiagram
    USERS ||--o| VOTER_PROFILES : owns
    USERS ||--o| KYC_VERIFICATIONS : undergoes
    USERS ||--o| TRUSTEE_ACCOUNTS : assigned_slot
    USERS ||--o{ NOTIFICATIONS : receives
    KYC_VERIFICATIONS ||--o{ KYC_DOCUMENTS : encrypts_private
    KYC_VERIFICATIONS ||--o{ KYC_VERIFICATION_ATTEMPTS : tracks
    KYC_VERIFICATIONS ||--o{ KYC_ADMIN_REVIEWS : audited_by
    VOTER_PROFILES ||--o{ VOTER_ELIGIBILITY : granted_for
    ELECTIONS ||--o{ ELECTION_CANDIDATES : lists_max_8
    CANDIDATES ||--o{ ELECTION_CANDIDATES : competes_in
    ELECTIONS ||--o{ VOTER_ELIGIBILITY : freezes_roll
    ELECTIONS ||--o{ VOTING_AUTHORIZATIONS : issues_5min_token
    ELECTIONS ||--o{ VOTER_PARTICIPATION : logs_turnout_no_choice
    ELECTIONS ||--o{ BALLOT_METADATA : stores_anonymous_ecies
    ELECTIONS ||--o{ TRUSTEE_TALLY_APPROVALS : collects_2_of_3
    ELECTIONS ||--o{ ELECTION_RESULTS : certifies
    AUDIT_LOGS {
        bigint id PK
        string actor_role
        string action
        string prev_hash
        string entry_hash
    }
```

---

## 6. Live Rendered Application Screenshots & Functional Data-Entry Showcase

All 14 screenshots below were rendered directly from the live VOTEX Flutter codebase across Mobile (`412x915`) and Windows Desktop (`1280x820`) viewports, verified with **0 RenderFlex overflows**.

### Figure 1 — Mobile Luxury Dark Welcome Portal
![Mobile Welcome Screen](screenshots/01_mobile_welcome.png)

### Figure 2 — Citizen Voter Registration with Realistic Data Entry
![Voter Registration Data Entry](screenshots/02_mobile_voter_registration_data_entry.png)

### Figure 3 — Mobile Email OTP Verification (6-Digit Code Entry & 60s Resend Timer)
![Email OTP Verification](screenshots/11_mobile_email_otp_verification.png)

### Figure 4 — Mobile Multi-Layer Citizen Identity Verification Center (7-Factor KYC)
![Citizen KYC Verification Center](screenshots/12_mobile_kyc_verification_center.png)

### Figure 5 — Mobile Voter Dashboard (Verified Status, Voting Pass & Floating Capsule Dock)
![Mobile Voter Dashboard](screenshots/03_mobile_voter_dashboard.png)

### Figure 6 — Mobile Official Voting Booth (Candidate Portrait Selection)
![Mobile Voting Booth Candidate Selection](screenshots/04_mobile_voting_booth_selection.png)

### Figure 7 — Candidate-Free & Hash-Free Private Ballot Confirmation Screen
![Private Ballot Confirmation Receipt](screenshots/05_mobile_sealed_ballot_receipt.png)

### Figure 8 — Desktop Admin Enterprise Command Center (Collapsible Sidebar, KPIs & Spline Chart)
![Desktop Admin Command Center](screenshots/10_desktop_admin_command_center.png)

### Figure 9 — Desktop Admin Voter Management DataTable (Search, Status Filters & Actions)
![Desktop Admin Voter DataTable](screenshots/06_desktop_admin_voter_datatable.png)

### Figure 10 — Desktop Enterprise Admin KYC Center (Masked Queue, Flags & Immutable Audit Trail)
![Desktop Admin KYC Center](screenshots/13_desktop_admin_kyc_center.png)

### Figure 11 — Desktop Admin Candidate Nominations Portrait Grid
![Desktop Admin Candidates Grid](screenshots/14_desktop_admin_candidates_grid.png)

### Figure 12 — Desktop Admin Create Election Modal with Realistic Data Entry & Presets
![Desktop Admin Create Election Data Entry](screenshots/07_desktop_admin_create_election_data_entry.png)

### Figure 13 — Desktop Independent Trustee Quorum Console (2-of-3 Certification Workflow)
![Desktop Trustee Quorum Console](screenshots/08_desktop_trustee_quorum_console.png)

### Figure 14 — Certified Election Results & Concentric Turnout Analytics
![Certified Election Results Analytics](screenshots/09_desktop_certified_results_analytics.png)

---

## 7. Automated Testing & Quality Assurance Summary

| Verification Layer | Command / Suite | Result |
|---|---|---|
| **Solidity Smart Contracts** | `npx hardhat test` (`contracts/`) | **8 / 8 PASSED** |
| **Backend TypeScript & API/KYC/Email Suites** | `npm run build && npm test` (`backend/`) | **0 errors • 14 / 14 PASSED** |
| **Live Dual Email Engine** | Resend API (`RESEND_LIVE`) + Google Gmail SMTP (`GMAIL_SMTP_LIVE`) failover | **LIVE VERIFIED** (Delivered real OTP email to `hurairaabu415@gmail.com`) |
| **Flutter Static Analysis** | `flutter analyze --no-pub` (`mobile/`) | **0 issues found** |
| **Flutter Unit, KYC, Overflow & Golden Tests** | `widget_test` (5) + `kyc_widget_test` (3) + `overflow_audit_test` (6) + `generate_screenshots_test` (10) | **24 / 24 PASSED • 0 RenderFlex Overflows** |
| **Vercel Production Web Build** | `flutter build web --release --no-pub` -> `mobile/build/web/` | **BUILT CLEANLY** |
| **Android AOT Release APK** | `flutter build apk --release --no-pub` -> `VOTEX-Android.apk` (`48.3 MB`) | **BUILT CLEANLY** |
