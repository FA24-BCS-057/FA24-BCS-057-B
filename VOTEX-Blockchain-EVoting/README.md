# VOTEX — The Future of Digital Democracy

**Cross-Platform (Android • iOS • Windows Desktop) Privacy-Preserving Blockchain E-Voting Platform**

Built with **Flutter 3.24+ (Material 3 + Riverpod)**, **Supabase PostgreSQL + Auth + Storage + Realtime**, **Node.js + Express + TypeScript REST API**, and **Ethereum Sepolia UUPS Smart Contracts + Single-Use EVT Token**.

---

## Brand & Visual Identity (Luxury Obsidian Futuristic Civic Theme)

| Token | Hex | Purpose |
|---|---|---|
| Deep Obsidian / Midnight Blue | `#080B16` / `#0C1224` | Layered dark canvas & floating desktop sidebar |
| Dark Navy / Deep Indigo | `#141D35` / `#1C2345` | Dashboard KPIs, election cards, candidate portraits & charts |
| Elevated Slate | `#252D49` | Modals, inputs, data table headers & hover highlights |
| Electric Violet / Royal Blue | `#9B6BFF` / `#5278FF` | Signature gradients, active navigation beacons & primary CTAs |
| Neon Cyan / Rich Magenta | `#36D9F5` / `#D66CFF` | Live indicators, turnout rings, spline charts & focus halos |
| Emerald / Champagne Gold | `#26D6A0` / `#E8C47A` | Verified badges, voting passes, Trustee slots & winner highlights |
| Primary / Secondary Text | `#F5F3FF` / `#A7B0C5` | High-contrast luxury dark-mode typography |

**Interactive Motion & Navigation Highlights:**
- **Desktop**: Expandable/collapsible floating glass sidebar with grouped sections (`COMMAND`, `OPERATIONS`, `GOVERNANCE`), glowing active indicators, hover lift effects, custom tooltips, and keyboard shortcuts (`Ctrl+1..5`, `Ctrl+R`).
- **Mobile (Android & iOS)**: Custom floating obsidian capsule dock with animated active pill indicators and live notification badges.
- **Scroll-Aware Animations**: Viewport-triggered fade/slide/scale reveals (`VotexScrollReveal`), top-edge scroll progress bar (`VotexScrollProgressLine`), parallax ambient backdrop, animated KPI counters, concentric turnout gauges, and Bezier spline area charts.

---

## Key Architectural Guarantees

1. **Three-Platform Shared Flutter Codebase (`mobile/`)**:
   - **Android** (APK / AAB ready, biometric & WalletConnect manifest hooks)
   - **iOS** (Xcode project configured with Face ID & wallet URL schemes; build/sign on macOS)
   - **Windows Desktop** (Native adaptive Midnight Navy Sidebar, keyboard shortcuts `Ctrl+1..5` & `Ctrl+R`, `DataTable` admin views, multi-column KPIs)
2. **Three Role-Separated Interfaces**:
   - **Citizen Voter Portal**: Registration, NADRA verification check, OTP verification, EVT token balance, active/upcoming/completed elections, candidate profiles, 4-step sealed voting booth, candidate-free receipt & history, notifications, FAQ/Guidelines.
   - **Election Commission Admin Portal**: Live DB metrics, voter search/filter/approve/reject/suspend, candidate management, election creation (hard ceiling of 8 candidates/round), close window & runoff controls, Trustee status, hash-chained audit logs — **zero access to individual ballot choices**.
   - **Independent Trustee Portal**: 3 separate non-admin Trustees (`T1 != T2 != T3`, `Admin != Trustee`), Shamir 2-of-3 decryption shares, cryptographic signing queue, quorum meter (`0/2 -> 1/2 -> 2/2`), low-turnout void finalization.
3. **End-to-End Cryptographic Ballot Privacy**:
   - Ballots are sealed using **X25519 ECIES + AES-256-GCM** to the election's threshold public key.
   - Election private keys are immediately split via **GF(256) 2-of-3 Shamir Secret Sharing** among the 3 Trustees and discarded.
   - Neither `ballot_metadata` nor smart contract events (`SealedBallotSubmitted`) ever store or emit plaintext candidate choices or voter-to-ballot links.
4. **Finalized Governance & Constitutional Rules**:
   - **Single-Use EVT Token**: Soulbound ERC-20 minted on verification (1 EVT) and atomically burned on ballot submission.
   - **Max 8 Candidates Per Round**: Enforced across PostgreSQL triggers, Backend API, Solidity smart contract, and Flutter UI.
   - **Academic Test Mode Anonymity Floors**: `minEligibleVoters >= 3` at start AND `minSubmittedBallots >= 3` before tally release (else `VOID_INSUFFICIENT_TURNOUT`).
   - **Deadlock Policy**: Ties advance only tied candidates to runoff rounds; if the final runoff ends in a tie, the system executes irreversible `DECLARE_VOID` (`VOID_DEADLOCK_TIE`).

---

## Project Structure

```text
mad project/
├── contracts/          # Solidity 0.8.28 UUPS Proxy (VotexElectionSystem) + VotexToken (EVT) + Hardhat tests
├── database/           # Supabase PostgreSQL SQL migrations (001 schema, 002 RLS, 003 triggers, 004 seed)
├── backend/            # Express + TypeScript REST API v1, ECIES/Shamir crypto, Sepolia ethers.js, Vitest suite
├── mobile/             # Three-Platform Flutter App (Android, iOS, Windows) + unit/widget tests
├── docs/               # Architecture, API Integration Report, Security Threat Model, Setup & Acceptance Report
├── scripts/            # Developer automation scripts
└── .env.example        # Master environment template (never commit real secrets)
```

---

## Quick Start

### 1. Run Smart Contract Tests (`contracts/`)
```powershell
cd "C:\Users\premier\Desktop\mad project\contracts"
npm.cmd install
npx.cmd hardhat test
npm.cmd run export:abi
```

### 2. Start & Test Backend API (`backend/`)
```powershell
cd "C:\Users\premier\Desktop\mad project\backend"
Copy-Item .env.example .env
npm.cmd install
npm.cmd test
npm.cmd run dev
```
- API Base URL: `http://localhost:4000/api/v1`
- OpenAPI Swagger Docs: `http://localhost:4000/api/v1/docs`

### 3. Run Flutter App (`mobile/`)
```powershell
cd "C:\Users\premier\Desktop\mad project\mobile"
flutter pub get
flutter test
# Android emulator / device:
flutter run -d android
# Windows Desktop (requires Windows Developer Mode enabled for plugin symlinks):
flutter run -d windows
```

### Sandbox Demo Accounts (Local Development Only)
| Role | Email | Password |
|---|---|---|
| Citizen Voter 1 (Verified, 1 EVT) | `voter1@votex.civic` | `Voter@Votex2026!` |
| Citizen Voter 2 (Verified, 1 EVT) | `voter2@votex.civic` | `Voter@Votex2026!` |
| Citizen Voter 3 (Verified, 1 EVT) | `voter3@votex.civic` | `Voter@Votex2026!` |
| Election Commission Admin | `admin@votex.civic` | `Admin@Votex2026!` |
| Independent Trustee #1 | `trustee1@votex.civic` | `Trustee@Votex2026!` |
| Independent Trustee #2 | `trustee2@votex.civic` | `Trustee@Votex2026!` |
| Independent Trustee #3 | `trustee3@votex.civic` | `Trustee@Votex2026!` |

---

## Documentation Index

- [System Architecture & Reference Audit](docs/ARCHITECTURE.md)
- [API Discovery & Integration Report](docs/API_INTEGRATION_REPORT.md)
- [Security Architecture & Threat Model](docs/SECURITY_THREAT_MODEL.md)
- [Supabase, Firebase, Sepolia & Multi-Platform Build Guide](docs/SETUP_AND_DEPLOYMENT_GUIDE.md)
- [Vercel + Render Deployment & Real Email OTP (Resend + Gmail) Guide](docs/VERCEL_RENDER_EMAIL_DEPLOYMENT_GUIDE.md)
- [Identity Verification Architecture & QA Report](docs/VERIFICATION_QA_REPORT.md)
- [Final Project Acceptance Report](docs/PROJECT_ACCEPTANCE_REPORT.md)
