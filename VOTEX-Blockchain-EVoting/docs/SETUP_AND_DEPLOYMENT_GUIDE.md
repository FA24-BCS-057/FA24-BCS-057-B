# VOTEX — Setup, Deployment & Multi-Platform Build Guide

## 1. Supabase Database Setup

1. Create a new Supabase project at https://supabase.com/dashboard.
2. Open **SQL Editor** and execute the 4 migrations in exact order:
   1. `database/migrations/001_initial_schema.sql`
   2. `database/migrations/002_rls_policies.sql`
   3. `database/migrations/003_functions_and_triggers.sql`
   4. `database/migrations/004_seed_demo_data.sql` (optional sandbox demo seed)
3. Copy your project credentials from **Settings -> API**:
   - Put `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY` into `backend/.env`.
   - Pass ONLY `SUPABASE_URL` and `SUPABASE_ANON_KEY` to Flutter via `--dart-define` (NEVER `SUPABASE_SERVICE_ROLE_KEY`).

---

## 2. Firebase Cloud Messaging (FCM) Setup

1. Create a Firebase project at https://console.firebase.google.com/.
2. Register Android app (`civic.votex.votex_mobile`) and download `google-services.json` into `mobile/android/app/`.
3. Register iOS app (`civic.votex.votexMobile`) and download `GoogleService-Info.plist` into `mobile/ios/Runner/`.
4. Generate a Firebase Service Account JSON key (Project Settings -> Service Accounts) and set `FIREBASE_PROJECT_ID`, `FIREBASE_CLIENT_EMAIL`, and `FIREBASE_PRIVATE_KEY` in `backend/.env`.

---

## 3. Ethereum Sepolia Smart Contract Deployment

```powershell
cd "C:\Users\premier\Desktop\mad project\contracts"
Copy-Item .env.example .env
# Populate SEPOLIA_RPC_URL, DEPLOYER_PRIVATE_KEY (funded with Sepolia ETH),
# ADMIN_ADDRESS, TRUSTEE_1_ADDRESS, TRUSTEE_2_ADDRESS, TRUSTEE_3_ADDRESS (3 distinct non-admin wallets)
npm.cmd install
npx.cmd hardhat test
npm.cmd run deploy:sepolia
npm.cmd run export:abi
```

Existing verified Pakistan E-Voting Sepolia contracts (from `C:\Projects\Voting` SRS):
- `eVotingSystem (UUPS Proxy)`: `0x4B767a2856F695Cb1e797879236cfa306B5eC4F0`
- `EVT Token`: `0x80F11925940F0aEF883B03B17fD9A4220aBF4302`

After deploying `VotexElectionSystem` v2 to Sepolia, copy the generated addresses from `contracts/deployed_addresses.json` into `backend/.env` (`VOTEX_ELECTION_PROXY_ADDRESS` and `VOTEX_EVT_TOKEN_ADDRESS`).

---

## 4. Backend API Setup & Testing

```powershell
cd "C:\Users\premier\Desktop\mad project\backend"
Copy-Item .env.example .env
npm.cmd install
npm.cmd run build
npm.cmd test
npm.cmd run dev
```

Open Swagger API docs at `http://localhost:4000/api/v1/docs`.

---

## 5. Three-Platform Flutter Build Guide (`mobile/`)

### A. Android APK & Play Store App Bundle (AAB)
```powershell
cd "C:\Users\premier\Desktop\mad project\mobile"
flutter pub get
# Debug APK:
flutter build apk --debug --dart-define=VOTEX_API_BASE_URL=http://10.0.2.2:4000/api/v1
# Release APK:
flutter build apk --release --dart-define=VOTEX_API_BASE_URL=https://api.votex.civic/api/v1
# Google Play Release AAB:
flutter build appbundle --release --dart-define=VOTEX_API_BASE_URL=https://api.votex.civic/api/v1
```
Output APK path: `mobile/build/app/outputs/flutter-apk/app-debug.apk`.

### B. Windows Desktop Executable
> **Prerequisite on Windows**: Enable **Windows Developer Mode** (`start ms-settings:developers`) so Flutter plugins can create symlinks, and install Visual Studio 2022 with the **"Desktop development with C++"** workload.

```powershell
cd "C:\Users\premier\Desktop\mad project\mobile"
flutter pub get
flutter build windows --release --dart-define=VOTEX_API_BASE_URL=http://127.0.0.1:4000/api/v1
```
Output executable: `mobile/build/windows/x64/runner/Release/votex_mobile.exe`.

### C. iOS Mobile Build (On macOS with Xcode)
iOS binaries cannot be compiled on Windows and must be signed/built on macOS:
```bash
cd mobile
flutter pub get
cd ios && pod install && cd ..
flutter build ipa --release \
  --dart-define=VOTEX_API_BASE_URL=https://api.votex.civic/api/v1 \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY
```
Open `mobile/ios/Runner.xcworkspace` in Xcode to assign your Apple Developer Team, Provisioning Profile, and Push Notifications capability before uploading to App Store Connect.
