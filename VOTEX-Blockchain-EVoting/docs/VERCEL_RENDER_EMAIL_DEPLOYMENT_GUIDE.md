# VOTEX — Step-by-Step Production Deployment & Real Email OTP Setup Guide
## (Zero Prior API/DevOps Knowledge Required — Exact Menu & Field Names)

Everything in your codebase is already wired, tested, and configured (`render.yaml`, `vercel.json`, Resend API, Google Gmail SMTP & OAuth2, Supabase PostgreSQL migrations, and production Flutter Web + Android Release APK).

> **Honest Status Notice**: Because Render, Vercel, GitHub, Resend, Google, and Supabase require your own personal account logins and API key creation, this PC could not log into your accounts automatically. Follow the simple step-by-step clicks below (~10 minutes) to take VOTEX 100% live worldwide!

---

## Step 1: Set Up Real Email OTP Sending (Choose Option A, Option B, or Both!)

> **Audit Note**: Your previous `C:\Projects\Voting` and `C:\Projects\E Voting` projects did **not** contain any Google Email or Resend API keys (they only had Ethereum/Hardhat blockchain settings). VOTEX now includes a full production dual-provider email engine supporting **both Resend API and Google Gmail** with automatic failover!

### Option A — Resend API (Recommended for Render, 3,000 Free Emails/Month)
1. Go to **https://resend.com** and sign up / sign in with Google or GitHub.
2. In the left sidebar, click **API Keys** -> click **Create API Key**.
   - **Name**: `VOTEX Production`
   - **Permission**: Select **Sending access** (least privilege).
3. Copy the generated key starting with `re_...` (keep it private — never share it in chat or commit to GitHub).
4. **Resend Free Tier Note**:
   - Without a custom domain, Resend lets you send from `onboarding@resend.dev` **only to your own Resend account email** (great for testing!).
   - To send OTPs to **any citizen's email address**, either verify your domain under **Domains -> Add Domain** OR also enable **Option B (Gmail App Password)** below so VOTEX automatically delivers to ANY email address for free!

### Option B — Google Gmail App Password (Works Instantly to ANY Email Address, Zero Domain Needed!)
1. Open your Google Account: **https://myaccount.google.com/security**.
2. Under **How you sign in to Google**, make sure **2-Step Verification** is turned **ON**.
3. Go to **https://myaccount.google.com/apppasswords** (or search **"App passwords"** in the top search bar of Google Account).
4. Enter App name: `VOTEX Email OTP` and click **Create**.
5. Copy the **16-character password** shown on screen (e.g., `abcd efgh ijkl mnop`).
6. You will paste your Gmail address as `GMAIL_USER` and that 16-character password as `GMAIL_APP_PASSWORD` on Render!

> **Automatic Failover**: If you configure **both** `RESEND_API_KEY` AND `GMAIL_USER`/`GMAIL_APP_PASSWORD` with `EMAIL_PROVIDER=AUTO`, VOTEX tries Resend first and automatically fails over to Gmail SMTP if Resend rejects an unverified recipient!

---

## Step 2: Connect Free Supabase PostgreSQL Database (Persistent Cloud Data)
1. Sign in at **https://supabase.com/dashboard** -> click **New Project** -> name it `votex-prod`.
2. In the left menu, open **SQL Editor** -> **New Query** -> run these 5 files in order from `database/migrations/`:
   1. `001_initial_schema.sql`
   2. `002_rls_policies.sql`
   3. `003_functions_and_triggers.sql`
   4. `004_seed_demo_data.sql`
   5. `005_identity_verification_kyc.sql`
3. Go to **Project Settings** (gear icon) -> **API** and copy:
   - **Project URL** -> `SUPABASE_URL`
   - **anon public** key -> `SUPABASE_ANON_KEY`
   - **service_role secret** key -> `SUPABASE_SERVICE_ROLE_KEY` (**backend Render ONLY — never inside Flutter!**)

---

## Step 3: Deploy Backend API to Render (Live 24/7 URL)
1. Upload the `C:\Users\premier\Desktop\mad project` folder to a **Private GitHub Repository** (create a repo on https://github.com/new and push/upload; `.gitignore` prevents secrets from ever being uploaded).
2. Go to **https://dashboard.render.com** -> click **New +** -> click **Blueprint** -> select your GitHub repository.
3. Render automatically reads `render.yaml` and configures:
   - **Root Directory**: `backend`
   - **Build Command**: `npm ci && npm run build`
   - **Start Command**: `npm run start`
   - **Health Check Path**: `/api/v1/system/health`
   - **Crypto Secrets** (`JWT_SECRET`, `CNIC_HMAC_PEPPER`, `CNIC_AES_KEY_HEX`, `BALLOT_HMAC_SECRET`, `KYC_DOC_SIGNING_SECRET`): auto-generated securely by Render!
4. Under **Environment Variables**, fill in:
   - `RESEND_API_KEY` = your `re_...` key (from Step 1A)
   - `GMAIL_USER` = your Gmail address (from Step 1B)
   - `GMAIL_APP_PASSWORD` = your 16-char Google App Password (from Step 1B)
   - `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY` (from Step 2)
   - `CORS_ORIGINS` = `*` (or your Vercel URL once deployed in Step 4)
5. Click **Apply / Deploy**. After ~2 minutes, Render gives you a permanent HTTPS URL like:
   `https://votex-backend-api.onrender.com`
6. Open `https://votex-backend-api.onrender.com/api/v1/system/health` — confirm `"status": "ok"` and `"emailEngine": { "configured": true }`.

---

## Step 4: Deploy Web Frontend to Vercel
1. Once you have your live Render URL, rebuild the web bundle with 1 command:
   ```powershell
   powershell -ExecutionPolicy Bypass -File "C:\Users\premier\Desktop\mad project\scripts\build-web-vercel.ps1" -RenderApiUrl "https://votex-backend-api.onrender.com"
   ```
2. Go to **https://vercel.com/new**:
   - Import your GitHub repository (Vercel reads `vercel.json` -> `outputDirectory: mobile/build/web` with SPA rewrites so refreshes never 404), **OR**
   - Deploy `mobile/build/web` directly.
3. Copy your live Vercel URL (e.g., `https://votex-digital-democracy.vercel.app`) into Render's `FRONTEND_URL` environment variable.

---

## Step 5: Use Your Android Release APK Anywhere (Mobile Data or Any Wi-Fi!)
1. **Instant (Zero Rebuild Needed)**:
   - Install `VOTEX-Android.apk` on your Android phone.
   - Open VOTEX -> tap **Sign In** -> tap the **Server icon** (top-right) -> enter `https://votex-backend-api.onrender.com/api/v1` -> tap **Save**. Saved permanently!
2. **Permanent Baked-In Production APK (1 Command)**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File "C:\Users\premier\Desktop\mad project\scripts\build-apk-release.ps1" -RenderApiUrl "https://votex-backend-api.onrender.com"
   ```
   Generates a fresh `VOTEX-Android.apk` pointed permanently to your live Render HTTPS backend!
