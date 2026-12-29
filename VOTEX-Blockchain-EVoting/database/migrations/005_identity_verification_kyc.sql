-- ============================================================================
-- VOTEX Migration 005: Enterprise Multi-Layer Identity Verification & Admin KYC
-- Preserves STRICT BALLOT PRIVACY SEPARATION:
--   ZERO foreign keys or joins between kyc_* identity tables and ballot_metadata.
--   ZERO raw fingerprint images or biometric templates stored in any table.
-- ============================================================================

-- 1. Verification State Machine & Per-Factor Status Enumerations
DO $$ BEGIN
  CREATE TYPE kyc_state_enum AS ENUM (
    'NOT_STARTED',
    'MOBILE_PENDING',
    'EMAIL_PENDING',
    'IDENTITY_DOCUMENT_PENDING',
    'FACE_VERIFICATION_PENDING',
    'BIOMETRIC_SETUP_PENDING',
    'OFFICIAL_VERIFICATION_PENDING',
    'MANUAL_REVIEW',
    'APPROVED',
    'REJECTED',
    'REVERIFICATION_REQUIRED',
    'SUSPENDED'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE kyc_factor_status_enum AS ENUM (
    'pending',
    'verified',
    'passed',
    'failed',
    'format_validated',
    'document_submitted',
    'manual_review',
    'official_verified',
    'provider_unconfigured',
    'enabled',
    'not_available',
    'not_enrolled'
  );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- 2. Applicant Multi-Factor KYC Verification Record (1 per voter user)
CREATE TABLE IF NOT EXISTS public.kyc_verifications (
  id                          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                     UUID NOT NULL UNIQUE REFERENCES public.users(id) ON DELETE CASCADE,
  voter_profile_id            UUID REFERENCES public.voter_profiles(id) ON DELETE SET NULL,
  registration_reference      TEXT NOT NULL UNIQUE,
  state                       kyc_state_enum NOT NULL DEFAULT 'NOT_STARTED',

  -- Factor A: Mobile Number Verification
  mobile_status               kyc_factor_status_enum NOT NULL DEFAULT 'pending',
  mobile_e164_blind_index     TEXT UNIQUE,
  mobile_masked               TEXT,
  mobile_verified_at          TIMESTAMPTZ,
  mobile_provider             TEXT,
  mobile_provider_ref         TEXT,

  -- Factor B: Email Verification
  email_status                kyc_factor_status_enum NOT NULL DEFAULT 'pending',
  email_verified_at           TIMESTAMPTZ,
  email_provider              TEXT,
  email_provider_ref          TEXT,

  -- Factor C: CNIC / Official Identity Verification
  cnic_status                 kyc_factor_status_enum NOT NULL DEFAULT 'pending',
  cnic_format_valid           BOOLEAN NOT NULL DEFAULT FALSE,
  cnic_document_submitted_at  TIMESTAMPTZ,
  cnic_provider               TEXT,
  cnic_provider_status        TEXT,
  cnic_provider_ref           TEXT,
  cnic_official_verified_at   TIMESTAMPTZ,

  -- Factor D: Live Facial Verification & Liveness Detection (Provider-backed only)
  face_status                 kyc_factor_status_enum NOT NULL DEFAULT 'pending',
  liveness_status             kyc_factor_status_enum NOT NULL DEFAULT 'pending',
  face_confidence             NUMERIC(5,2),
  liveness_score              NUMERIC(5,2),
  face_provider               TEXT,
  face_provider_ref           TEXT,
  face_failure_reason         TEXT,
  face_verified_at            TIMESTAMPTZ,

  -- Factor E: Platform Device Biometric Authentication (ZERO raw fingerprint templates!)
  biometric_status            kyc_factor_status_enum NOT NULL DEFAULT 'not_enrolled',
  biometric_method            TEXT NOT NULL DEFAULT 'none',
  biometric_platform          TEXT,
  biometric_enrolled_at       TIMESTAMPTZ,

  -- Consent, Retention & Governance
  consent_accepted            BOOLEAN NOT NULL DEFAULT FALSE,
  consent_version             TEXT,
  consent_accepted_at         TIMESTAMPTZ,
  retention_expires_at        TIMESTAMPTZ,

  -- Admin Review State
  is_flagged                  BOOLEAN NOT NULL DEFAULT FALSE,
  flag_reason                 TEXT,
  additional_docs_requested   BOOLEAN NOT NULL DEFAULT FALSE,
  additional_docs_message     TEXT,
  admin_decision_reason       TEXT,
  admin_reviewed_by           UUID REFERENCES public.users(id),
  admin_reviewed_at           TIMESTAMPTZ,

  created_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_kyc_verifications_state ON public.kyc_verifications(state);
CREATE INDEX IF NOT EXISTS idx_kyc_verifications_flagged ON public.kyc_verifications(is_flagged);

-- 3. SMS & Email OTP Challenges (Hashed OTPs, Cooldown, Attempt Limits, Anti-Replay)
CREATE TABLE IF NOT EXISTS public.kyc_otp_challenges (
  id                          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                     UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  channel                     TEXT NOT NULL CHECK (channel IN ('sms', 'email')),
  target_masked               TEXT NOT NULL,
  target_hash                 TEXT NOT NULL,
  purpose                     TEXT NOT NULL CHECK (purpose IN ('mobile_verify', 'email_verify', 'email_change', 'reverify')),
  code_hash                   TEXT NOT NULL,
  attempts                    INT NOT NULL DEFAULT 0,
  max_attempts                INT NOT NULL DEFAULT 5,
  locked_until                TIMESTAMPTZ,
  resend_available_at         TIMESTAMPTZ NOT NULL,
  expires_at                  TIMESTAMPTZ NOT NULL,
  consumed_at                 TIMESTAMPTZ,
  provider_name               TEXT NOT NULL,
  provider_message_id         TEXT,
  delivery_status             TEXT NOT NULL,
  created_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_kyc_otp_user_channel ON public.kyc_otp_challenges(user_id, channel, created_at DESC);

-- 4. Private Identity Documents (Encrypted / Private Storage Only — Never Public!)
CREATE TABLE IF NOT EXISTS public.kyc_documents (
  id                          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                     UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  kyc_id                      UUID NOT NULL REFERENCES public.kyc_verifications(id) ON DELETE CASCADE,
  document_type               TEXT NOT NULL CHECK (document_type IN ('cnic_front', 'cnic_back', 'live_selfie_ephemeral', 'additional_document')),
  mime_type                   TEXT NOT NULL CHECK (mime_type IN ('image/jpeg', 'image/png', 'image/webp')),
  size_bytes                  INT NOT NULL CHECK (size_bytes > 0 AND size_bytes <= 5242880),
  sha256_digest               TEXT NOT NULL,
  storage_path                TEXT NOT NULL,
  encryption_iv               TEXT NOT NULL,
  retention_delete_at         TIMESTAMPTZ NOT NULL,
  deleted_at                  TIMESTAMPTZ,
  uploaded_at                 TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_kyc_documents_user ON public.kyc_documents(user_id, uploaded_at DESC);

-- 5. Verification Attempt History (Immutable Event Stream)
CREATE TABLE IF NOT EXISTS public.kyc_verification_attempts (
  id                          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                     UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  kyc_id                      UUID NOT NULL REFERENCES public.kyc_verifications(id) ON DELETE CASCADE,
  factor                      TEXT NOT NULL CHECK (factor IN ('mobile', 'email', 'cnic', 'face', 'liveness', 'biometric', 'official_id', 'consent')),
  outcome                     TEXT NOT NULL CHECK (outcome IN ('initiated', 'passed', 'failed', 'manual_review', 'provider_unconfigured', 'timeout', 'rate_limited')),
  provider_name               TEXT NOT NULL,
  provider_reference          TEXT,
  confidence_score            NUMERIC(5,2),
  failure_reason              TEXT,
  metadata                    JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_kyc_attempts_kyc ON public.kyc_verification_attempts(kyc_id, created_at DESC);

-- 6. Immutable Admin KYC Decisions & Sensitive Access Logs
CREATE TABLE IF NOT EXISTS public.kyc_admin_reviews (
  id                          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  kyc_id                      UUID NOT NULL REFERENCES public.kyc_verifications(id) ON DELETE CASCADE,
  applicant_user_id           UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  admin_user_id               UUID NOT NULL REFERENCES public.users(id),
  action                      TEXT NOT NULL CHECK (action IN (
    'approve', 'reject', 'request_documents', 'request_reverification',
    'flag', 'unflag', 'suspend', 'add_note', 'unmask_cnic', 'view_document'
  )),
  reason                      TEXT NOT NULL,
  internal_notes              TEXT,
  previous_state              kyc_state_enum,
  new_state                   kyc_state_enum,
  created_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_kyc_admin_reviews_kyc ON public.kyc_admin_reviews(kyc_id, created_at DESC);

-- Prevent mutation of immutable KYC audit tables
CREATE OR REPLACE FUNCTION public.prevent_kyc_audit_mutation()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'KYC audit and review history records are strictly immutable.';
END;
$$;

DROP TRIGGER IF EXISTS trg_immutable_kyc_reviews ON public.kyc_admin_reviews;
CREATE TRIGGER trg_immutable_kyc_reviews
  BEFORE UPDATE OR DELETE ON public.kyc_admin_reviews
  FOR EACH ROW EXECUTE FUNCTION public.prevent_kyc_audit_mutation();

DROP TRIGGER IF EXISTS trg_immutable_kyc_attempts ON public.kyc_verification_attempts;
CREATE TRIGGER trg_immutable_kyc_attempts
  BEFORE UPDATE OR DELETE ON public.kyc_verification_attempts
  FOR EACH ROW EXECUTE FUNCTION public.prevent_kyc_audit_mutation();

-- 7. Private Supabase Storage Bucket for Identity Documents (NEVER public)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('kyc-documents-private', 'kyc-documents-private', FALSE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp'])
ON CONFLICT (id) DO NOTHING;

-- 8. Row Level Security (RLS) Policies
ALTER TABLE public.kyc_verifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kyc_otp_challenges ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kyc_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kyc_verification_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kyc_admin_reviews ENABLE ROW LEVEL SECURITY;

-- Applicants can read only their own KYC summary (never other applicants' records)
CREATE POLICY kyc_verifications_self_select ON public.kyc_verifications
  FOR SELECT USING (auth.uid() = user_id);

-- Applicants can read only their own document metadata
CREATE POLICY kyc_documents_self_select ON public.kyc_documents
  FOR SELECT USING (auth.uid() = user_id);

-- Applicants can read only their own attempt timeline
CREATE POLICY kyc_attempts_self_select ON public.kyc_verification_attempts
  FOR SELECT USING (auth.uid() = user_id);

-- OTP challenges and admin review logs are backend service-role only (no direct client access)
-- (Service role bypasses RLS; zero client SELECT/INSERT/UPDATE/DELETE policies granted.)
