# VOTEX — API Discovery & Integration Report

This report documents every external API evaluated, selected, integrated, or intentionally excluded for VOTEX across Android, iOS, Windows Desktop, and Backend services.

---

## 1. Integrated External APIs & Services

### 1.1 Supabase (PostgreSQL, Auth, Storage, Realtime)
- **Purpose**: Primary relational database, Row Level Security (RLS), candidate photo/logo storage buckets, and realtime election state subscriptions.
- **Official Documentation**: https://supabase.com/docs
- **Why Selected**: Native PostgreSQL triggers & RLS enforce constitutional voting invariants (max 8 candidates, Admin != Trustee separation, 2-of-3 quorum) directly at the database layer, with first-party SDKs for both TypeScript (`@supabase/supabase-js`) and Flutter (`supabase_flutter`).
- **Pricing**: Free tier (500 MB DB, 1 GB storage, 50,000 MAU); Pro from \$25/month.
- **Required Credentials**:
  - Mobile/Desktop (`--dart-define`): `SUPABASE_URL`, `SUPABASE_ANON_KEY` (public only; NEVER service role!).
  - Backend (`.env`): `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`.
- **Integration Location**: `database/migrations/001..004_*.sql`, `backend/src/store/dataStore.ts`, `mobile/lib/main.dart`.
- **Testing Status**: SQL migrations authored; backend connects automatically when env vars are set and falls back cleanly to local relational sandbox store for zero-credential CI/automated tests.
- **Remaining Limitations**: Requires the user to create a Supabase project, run the 4 SQL migrations, and paste credentials into `.env`.

### 1.2 Ethereum Sepolia JSON-RPC Provider (PublicNode / Alchemy / Infura)
- **Purpose**: Reading live Sepolia chain state, EVT balances, transaction receipts, and connecting to deployed UUPS contracts (`chainId: 11155111`).
- **Official Documentation**: https://ethereum.org/en/developers/docs/apis/json-rpc/ & https://docs.ethers.org/v6/
- **Why Selected**: Standard EVM RPC interface via `ethers.js v6`; defaults to PublicNode free Sepolia endpoint and seamlessly upgrades to Alchemy/Infura via `SEPOLIA_RPC_URL`.
- **Pricing**: Free (PublicNode public RPC; Alchemy/Infura generous free testnet tiers).
- **Required Credentials**: Optional `SEPOLIA_RPC_URL` (defaults to `https://ethereum-sepolia-rpc.publicnode.com`).
- **Integration Location**: `backend/src/services/blockchainService.ts`, `backend/src/routes/systemRoutes.ts`.
- **Testing Status**: Unit tested with Chain ID validation (`11155111` enforced, non-Sepolia rejected), wallet checksum validation, unsigned EIP-1559 transaction encoding, and graceful offline timeout fallback.

### 1.3 Etherscan Sepolia API v2 (Blockchain Explorer API)
- **Purpose**: Verifying confirmed transaction receipts and providing deep links to Sepolia Etherscan for public auditability.
- **Official Documentation**: https://docs.etherscan.io/etherscan-v2
- **Why Selected**: Official Ethereum explorer API with unified v2 chainid routing (`chainid=11155111`), integrated with exponential backoff retry on HTTP 429/5xx.
- **Pricing**: Free tier (5 calls/sec, up to 100,000 calls/day).
- **Required Credentials**: `ETHERSCAN_API_KEY` (backend `.env` only).
- **Integration Location**: `backend/src/adapters/externalAdapters.ts` (`queryEtherscanSepoliaTx`), `backend/src/routes/systemRoutes.ts` (`GET /api/v1/system/blockchain/tx/:txHash`).
- **Testing Status**: Retry logic and graceful unconfigured fallback verified; live Etherscan queries activate automatically once `ETHERSCAN_API_KEY` is provided.

### 1.4 WalletConnect v2 / Reown (Non-Custodial Mobile Wallet Connectivity)
- **Purpose**: Connecting MetaMask / Trust Wallet / Rainbow on Android & iOS to sign Sepolia transactions without ever storing private keys in VOTEX.
- **Official Documentation**: https://docs.reown.com/appkit/flutter/core/installation
- **Why Selected**: Industry-standard non-custodial wallet handshake supporting deep links (`metamask://`, `wc://`, `votex://`) configured in both `AndroidManifest.xml` and `ios/Runner/Info.plist`.
- **Pricing**: Free tier (Reown Cloud Project ID).
- **Required Credentials**: `WALLETCONNECT_PROJECT_ID` (public client ID passed via `--dart-define`).
- **Integration Location**: `mobile/android/app/src/main/AndroidManifest.xml`, `mobile/ios/Runner/Info.plist`, `backend/src/services/blockchainService.ts` (`prepareSealedBallotTransaction`).
- **Testing Status**: Deep-link URL schemes and unsigned transaction payload builder verified; live WalletConnect session requires a Reown Project ID and an installed mobile wallet app on a physical device/emulator.

### 1.5 Firebase Cloud Messaging (FCM HTTP v1)
- **Purpose**: Push notifications for voter registration approval, election announcements, reminders, candidate-free ballot receipts, and certified results.
- **Official Documentation**: https://firebase.google.com/docs/cloud-messaging
- **Why Selected**: Zero-cost cross-platform push delivery for Android & iOS backed by in-app PostgreSQL notifications (`notifications` + `fcm_device_tokens`).
- **Pricing**: Free (unlimited standard push notifications).
- **Required Credentials**: `FIREBASE_PROJECT_ID`, `FIREBASE_CLIENT_EMAIL`, `FIREBASE_PRIVATE_KEY` (backend `.env`) + `google-services.json` / `GoogleService-Info.plist` (mobile).
- **Integration Location**: `backend/src/adapters/externalAdapters.ts` (`sendFcmPushNotification`), `backend/src/routes/authRoutes.ts` (`POST /api/v1/auth/fcm-token`).
- **Testing Status**: Device token registration, in-app notification persistence, and sandbox FCM queue tested end-to-end; live device push requires Firebase project configuration files.

### 1.6 Resend Email API (with SMTP Fallback)
- **Purpose**: Transactional 6-digit OTP email verification, password reset codes, and official election lifecycle notices.
- **Official Documentation**: https://resend.com/docs/api-reference/emails/send-email
- **Why Selected**: Clean REST API with Bearer auth, superior deliverability over raw SMTP, generous free tier (3,000 emails/month, 100/day), automatic retry via `fetchWithRetry`, and SMTP/sandbox fallback.
- **Pricing**: Free tier (3,000 emails/month).
- **Required Credentials**: `RESEND_API_KEY` (or `SMTP_HOST`, `SMTP_USER`, `SMTP_PASS`) in backend `.env`.
- **Integration Location**: `backend/src/adapters/externalAdapters.ts` (`dispatchOtpEmail`), `backend/src/routes/authRoutes.ts`.
- **Testing Status**: Full OTP generation, SHA-256 hashing, expiry validation, and email verification/password reset workflows tested via Vitest; live email sending activates when `RESEND_API_KEY` or SMTP credentials are set.

### 1.7 Pinata IPFS Pinning API (Public Election Artifacts Only)
- **Purpose**: Immutable decentralized archiving of **public** certified election tally manifests (`tallyRootHash`, aggregate candidate counts, timestamps) — **STRICTLY NEVER voter PII or individual ballots**.
- **Official Documentation**: https://docs.pinata.cloud/api-reference/endpoint/ipfs/pin-json-to-ipfs
- **Why Selected**: Provides content-addressed public verification CIDs for certified results alongside Sepolia hashes.
- **Pricing**: Free tier (500 pinned files, 1 GB storage).
- **Required Credentials**: `PINATA_JWT` (backend `.env` only).
- **Integration Location**: `backend/src/adapters/externalAdapters.ts` (`pinPublicElectionManifestToIpfs`).
- **Testing Status**: Adapter and deterministic fallback CID generator implemented; live pinning activates when `PINATA_JWT` is set.

### 1.8 NADRA Official CNIC Identity Verification Adapter
- **Purpose**: Official 13-digit Pakistani CNIC identity verification against government records.
- **Official Documentation**: Institutional / Government MoU required (https://www.nadra.gov.pk/).
- **Why Selected**: Required by the Pakistan E-Voting SRS for one-person-one-vote citizen eligibility.
- **Pricing / Access**: Restricted government API (requires official institutional authorization; never scraped or bypassed).
- **Required Credentials**: `NADRA_ADAPTER_MODE=LIVE_NADRA`, `NADRA_API_URL`, `NADRA_API_KEY`.
- **Integration Location**: `backend/src/adapters/kycProviderAdapters.ts` (`verifyOfficialCnicIdentity`), `backend/src/routes/kycRoutes.ts`.
- **Testing Status**: Format validation, document submission, and unconfigured `MANUAL_REVIEW` routing tested via Vitest; NEVER falsely marks `official_verified` without live NADRA confirmation.

### 1.9 SMS OTP Gateway (Twilio Programmable Messaging / Vonage SMS)
- **Purpose**: Real SMS OTP delivery for international & Pakistan (`+92`) mobile number verification with 60s resend cooldown, 10-minute expiry, 5-attempt brute-force lockout, and duplicate-mobile prevention.
- **Official Documentation**: https://www.twilio.com/docs/messaging/api & https://developer.vonage.com/en/messaging/sms/overview
- **Why Selected**: Mature global + Pakistan (`+92`) carrier delivery with direct REST APIs and zero client-side secret exposure.
- **Pricing**: Trial credits free; pay-as-you-go per SMS.
- **Required Credentials**: `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_FROM_NUMBER` (or `VONAGE_API_KEY`, `VONAGE_API_SECRET`) in `backend/.env`.
- **Integration Location**: `backend/src/adapters/kycProviderAdapters.ts` (`dispatchSmsOtp`), `backend/src/routes/kycRoutes.ts`.
- **Testing Status**: Full OTP lifecycle (valid, wrong, expired, replay, cooldown, brute-force lockout, duplicate mobile block) tested via Vitest; in `NODE_ENV=production` refuses to fake SMS delivery when unconfigured.

### 1.10 Live Facial Verification & Anti-Spoofing Liveness (Face++ / Onfido / Sumsub)
- **Purpose**: 1:1 live camera selfie matching against encrypted CNIC portrait + anti-spoofing liveness scoring with configurable thresholds and automatic manual-review escalation.
- **Official Documentation**: https://console.faceplusplus.com/documents/5679308 & https://documentation.onfido.com/
- **Why Selected**: Provider-side biometric comparison eliminates storing facial templates locally; ephemeral selfies are purged immediately upon match pass.
- **Pricing**: Developer free tier (Face++); enterprise KYC pricing (Onfido/Sumsub).
- **Required Credentials**: `FACE_PROVIDER=FACEPP`, `FACEPP_API_KEY`, `FACEPP_API_SECRET` (or `ONFIDO_API_TOKEN` / `SUMSUB_APP_TOKEN`) in `backend/.env`.
- **Integration Location**: `backend/src/adapters/kycProviderAdapters.ts` (`runLiveFaceAndLivenessVerification`), `backend/src/routes/kycRoutes.ts`.
- **Testing Status**: Match pass, mismatch failure, liveness spoof failure, gallery rejection, timeout fallback, and unconfigured `MANUAL_REVIEW` routing verified via Vitest; NEVER fakes a `"passed"` result when credentials are absent.

---

## 2. Intentionally Excluded Services (Avoiding Bloat)

| Service | Decision | Rationale |
|---|---|---|
| **Maps / Geolocation API (Google Maps / Mapbox)** | Excluded | VOTEX uses constituency assignment (`NA-01`, etc.) rather than GPS polling-booth routing; tracking voter GPS location would harm ballot privacy and add unnecessary API costs. |
| **Third-Party Analytics / Ad Trackers** | Excluded | Deliberately omitted to preserve zero-telemetry citizen voting privacy. |
