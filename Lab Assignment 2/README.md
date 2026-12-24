# KinetixAuth 057 — Architectural Neo-Bank Identity Suite

**Course:** Mobile Application Development — Lab Assignment 2  
**Student:** Samiya (`FA24-BCS-057`, Section B)  
**Package:** `kinetix_auth_057`  
**Stack:** Flutter 3.24.3 • Dart 3.5.3 • Supabase Auth & PostgreSQL • Riverpod • Google Fonts

---

## Overview

**KinetixAuth 057** is a production-grade Flutter authentication and digital identity application powered by **Supabase Auth (PKCE)** and **PostgreSQL Row Level Security (RLS)**. Designed with an architectural neo-bank aesthetic, it delivers end-to-end account lifecycle management including registration with real-time cryptographic strength telemetry, email ownership verification, session persistence, password recovery, strict route protection, and live profile synchronization.

---

## Visual Identity & Signature UI

| Token | Value | Usage |
| :--- | :--- | :--- |
| **Midnight Sapphire Navy** | `#071426` | Split-canvas canopies, collapsing Passport header, primary branding |
| **Cobalt Electric** | `#2563EB` | Interactive CTAs, animated focus borders, active controls |
| **Alabaster Ice** | `#F8FAFC` | Workspace surface canvas & input backgrounds |
| **Glacier Cyan** | `#06B6D4` | Constellation vectors, prism highlights, focus icon accents |
| **Ice Tint** | `#E0F2FE` | Active requirement chips & icon containers |
| **Typography** | **Inter** + **JetBrains Mono** | Tight-tracked display headings + monospace UUIDs, timestamps & telemetry |

### Key Differentiators
- **Architectural Split-Canvas Layout:** Midnight Navy curved top canopy with custom dot-grid & constellation `CustomPainter` paired with a floating crisp white lower sheet.
- **Horizontal Linear Progress Onboarding:** 3-panel onboarding using animated linear progress tracks and bespoke geometric biometric prism vector art.
- **Circular Arc Password Strength Gauge:** Live radial `CustomPainter` dial scoring passwords across *Weak*, *Fair*, *Strong*, and *Fortress* tiers alongside compact policy chips (`8+ Chars`, `A-Z`, `a-z`, `0-9`, `Symbol`).
- **Collapsing Digital Identity Passport:** `SliverAppBar` Midnight Navy canopy featuring an interactive Passport Card (Welcome greeting, Email, 1-tap copyable Monospace UUID, Verified Seal, Member Since) and a drawer-free **Segmented Control** switching between **Identity Hub** and **Account Profile**.

---

## Features Implemented

1. **Animated Launch Splash (`LaunchSplashView`):** Custom biometric prism emblem, animated constellation backdrop, and automatic persisted session restoration.
2. **Welcome Onboarding (`WelcomeIntroView`):** Linear-progress 3-slide introduction with direct *Get Started* (Register) and *Sign In* actions.
3. **Account Registration (`CreateAccountView`):** Optional Full Name, Email, Password, Confirm Password, visibility toggles, Circular Arc Password Strength Gauge, interactive Terms of Service modal, duplicate account detection, and real Supabase `signUp`.
4. **Email Verification (`VerifyEmailView`):** Monospace email pill, 3-step verification protocol, live countdown **Resend Confirmation Email** (`resend(type: OtpType.signup)`), live **Verify & Refresh Status** check, and return to Sign In.
5. **Sign In Gateway (`SignInView`):** Email/Password authentication (`signInWithPassword`), **Remember Session** toggle persisted via `SharedPreferences`, **Forgot Password?** navigation, unconfirmed-email quick redirect, and runtime **Supabase Cloud Config** sheet.
6. **Password Recovery (`RecoverPasswordView`):** Real `resetPasswordForEmail` dispatch with confirmation banner and error handling.
7. **Protected Identity Hub (`IdentityHomeView`):** Guarded by `ProtectedWorkspaceGate`; renders collapsing Passport Header, Quick Security Actions, Session Security Telemetry, and Logout confirmation dialog.
8. **Account Profile (`AccountProfileView`):** Displays complete identity metadata and updates Full Name, Department, and Bio across both `auth.users` (`updateUser`) and `public.profiles` (PostgreSQL RLS).

---

## Clean Architecture

```text
lib/
├── main.dart
├── app/
│   └── kinetix_router_app.dart             # Named routes & ProtectedWorkspaceGate
├── core/
│   ├── components/
│   │   ├── arc_strength_dial.dart          # Radial CustomPainter password gauge
│   │   ├── connection_config_sheet.dart    # Local runtime Supabase config sheet
│   │   ├── kinetix_action_button.dart      # Neo-Bank CTA button variants
│   │   ├── kinetix_constellation_painter.dart # Dot-grid, constellation & prism art
│   │   ├── kinetix_input_field.dart        # Animated Cobalt-focus input field
│   │   └── kinetix_toast.dart              # Floating toasts & inline alert banners
│   ├── config/
│   │   └── cloud_auth_env.dart             # --dart-define + SharedPreferences resolver
│   ├── theme/
│   │   └── kinetix_design_system.dart      # Palette, Inter & JetBrains Mono theme
│   └── validation/
│       └── credential_validator.dart       # Validators & PasswordStrengthReport
└── modules/
    ├── identity/
    │   ├── data/gateways/
    │   │   └── supabase_identity_gateway.dart  # Real Supabase Auth + profiles CRUD
    │   ├── domain/
    │   │   ├── contracts/identity_gateway.dart
    │   │   └── models/identity_account.dart
    │   └── presentation/
    │       ├── state/identity_controller.dart  # Riverpod StateNotifier
    │       └── views/
    │           ├── launch_splash_view.dart
    │           ├── welcome_intro_view.dart
    │           ├── create_account_view.dart
    │           ├── verify_email_view.dart
    │           ├── sign_in_view.dart
    │           └── recover_password_view.dart
    ├── profile/presentation/views/
    │   └── account_profile_view.dart
    └── workspace/presentation/views/
        └── identity_home_view.dart
```

---

## Supabase Backend Setup

1. Create a project at [supabase.com](https://supabase.com/dashboard).
2. Open **SQL Editor** and execute [`supabase_schema.sql`](./supabase_schema.sql) to provision:
   - `public.profiles` table linked 1-to-1 with `auth.users`
   - Strict owner-only **Row Level Security (RLS)** policies
   - `on_auth_user_created` & `on_profile_updated` PostgreSQL triggers
3. In **Authentication → URL Configuration**, add the Android deep-link Redirect URL:
   ```text
   pk.edu.comsats.fa24bcs057.kinetixauth://auth-callback
   ```
4. Under **Authentication → Providers → Email**, ensure **Confirm email** is enabled for the full email verification workflow.

---

## Running Safely (Zero Hardcoded Secrets)

Private credentials and `service_role` keys are **never** hardcoded or committed. Provide your **Project URL** and **Public Anon Key** using either method:

### Option A — `--dart-define` (Recommended)
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-public-anon-key
```

### Option B — `--dart-define-from-file`
Copy `supabase_config.example.json` to an untracked `supabase_config.json` (git-ignored) and run:
```bash
flutter run --dart-define-from-file=supabase_config.json
```

### Option C — Runtime Cloud Config Sheet
Launch the app and tap **Cloud Config** in the top-right corner of the Sign In or Create Account canopy to save your Supabase URL and public anon key locally in `SharedPreferences`.

---

## Verification & Automated Tests

```bash
flutter pub get
flutter analyze
flutter test
```

The test suite in [`test/kinetix_auth_057_test.dart`](./test/kinetix_auth_057_test.dart) validates input rules, Circular Arc strength scoring, registration -> email confirmation, duplicate email error handling, sign-in & invalid credentials, password recovery, unauthorized route blocking, profile synchronization, and confirmed logout.

---

## Screenshots Checklist (`Screenshots/`)

Capture live emulator/device screenshots and place them inside `Screenshots/`:

- [ ] `01_splash_constellation.png` — Launch Splash with Prism & Constellation
- [ ] `02_onboarding_linear_progress.png` — Horizontal Linear Progress Onboarding
- [ ] `03_register_arc_strength_dial.png` — Registration with Circular Arc Strength Dial
- [ ] `04_verify_email_confirmation.png` — Verify Email Screen with Monospace Pill & Countdown
- [ ] `05_sign_in_gateway.png` — Sign In Gateway with Remember Session & Cloud Config
- [ ] `06_recover_password.png` — Password Recovery Dispatch Confirmation
- [ ] `07_identity_home_passport.png` — Collapsing Navy Sliver Header & Digital Identity Passport
- [ ] `08_account_profile_sync.png` — Account Profile Editor & Telemetry


## Application Output Screenshots

<p align="center">
  <img src="Screenshots/01_welcome_onboarding.png" width="240" alt="KinetixAuth 057 Welcome Onboarding" />
  &nbsp;
  <img src="Screenshots/02_registration_screen.png" width="240" alt="KinetixAuth 057 Registration & Arc Strength Dial" />
  &nbsp;
  <img src="Screenshots/03_email_confirmation_screen.png" width="240" alt="KinetixAuth 057 Email Confirmation" />
</p>
<p align="center">
  <img src="Screenshots/04_login_screen.png" width="240" alt="KinetixAuth 057 Login Screen" />
  &nbsp;
  <img src="Screenshots/05_home_identity_passport.png" width="240" alt="KinetixAuth 057 Digital Identity Passport" />
  &nbsp;
  <img src="Screenshots/06_account_profile_screen.png" width="240" alt="KinetixAuth 057 Account Profile" />
</p>
