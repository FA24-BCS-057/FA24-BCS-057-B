-- ==============================================================================
-- VOTEX — The Future of Digital Democracy
-- Migration 001: Core Relational Schema (Supabase PostgreSQL)
--
-- PRIVACY-BY-DESIGN INVARIANT:
--   * `ballot_metadata` NEVER contains voter_id, user_id, wallet_address,
--     or plaintext candidate_id.
--   * `voter_participation` tracks ONLY whether a voter has participated in
--     a round, with ZERO foreign key or correlation to `ballot_metadata`.
--   * CNIC values are stored ONLY as HMAC-SHA256 blind indexes and
--     AES-256-GCM encrypted envelopes — never plaintext.
-- ==============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ------------------------------------------------------------------------------
-- 1. ENUM TYPES
-- ------------------------------------------------------------------------------
DO $$ BEGIN
    CREATE TYPE user_role AS ENUM ('voter', 'admin', 'trustee', 'candidate');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
    CREATE TYPE account_status AS ENUM ('active', 'suspended', 'revoked');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
    CREATE TYPE verification_status AS ENUM ('unsubmitted', 'pending', 'approved', 'rejected');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
    CREATE TYPE election_status AS ENUM (
        'draft',
        'scheduled',
        'active',
        'closed_awaiting_tally',
        'runoff_pending',
        'finalized',
        'void_insufficient_turnout',
        'void_deadlock_tie'
    );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
    CREATE TYPE auth_token_status AS ENUM ('issued', 'consumed', 'expired', 'revoked');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
    CREATE TYPE notification_category AS ENUM (
        'registration',
        'approval',
        'election_announcement',
        'election_reminder',
        'voting_confirmation',
        'election_completed',
        'results_published',
        'trustee_action',
        'security_alert'
    );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- ------------------------------------------------------------------------------
-- 2. USERS (Linked 1:1 with Supabase auth.users or standalone JWT auth)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    auth_user_id UUID UNIQUE,
    email TEXT UNIQUE NOT NULL,
    password_hash TEXT,
    full_name TEXT NOT NULL,
    phone TEXT,
    role user_role NOT NULL DEFAULT 'voter',
    status account_status NOT NULL DEFAULT 'active',
    email_verified BOOLEAN NOT NULL DEFAULT FALSE,
    wallet_address TEXT UNIQUE,
    avatar_url TEXT,
    last_login_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_wallet_format CHECK (
        wallet_address IS NULL OR wallet_address ~ '^0x[a-fA-F0-9]{40}$'
    )
);

CREATE INDEX IF NOT EXISTS idx_users_role ON public.users(role);
CREATE INDEX IF NOT EXISTS idx_users_wallet ON public.users(LOWER(wallet_address));

-- ------------------------------------------------------------------------------
-- 3. VOTER PROFILES (Encrypted CNIC + Blind Index; Zero Vote Data)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.voter_profiles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL UNIQUE REFERENCES public.users(id) ON DELETE CASCADE,
    cnic_blind_index TEXT NOT NULL UNIQUE,       -- HMAC-SHA256(pepper, normalized_cnic)
    cnic_encrypted TEXT NOT NULL,                 -- AES-256-GCM envelope (iv:tag:ciphertext)
    cnic_last4 TEXT NOT NULL,                     -- Masked display suffix only
    age INTEGER NOT NULL CHECK (age >= 18),
    constituency TEXT NOT NULL DEFAULT 'NA-01',
    address TEXT,
    wallet_address TEXT NOT NULL UNIQUE,
    verification_status verification_status NOT NULL DEFAULT 'pending',
    nadra_adapter TEXT NOT NULL DEFAULT 'SANDBOX_MOCK',
    nadra_verified_at TIMESTAMPTZ,
    evt_token_balance NUMERIC(36, 0) NOT NULL DEFAULT 0,
    onchain_registered BOOLEAN NOT NULL DEFAULT FALSE,
    onchain_verified BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_voter_wallet CHECK (wallet_address ~ '^0x[a-fA-F0-9]{40}$')
);

CREATE INDEX IF NOT EXISTS idx_voter_profiles_status ON public.voter_profiles(verification_status);

-- ------------------------------------------------------------------------------
-- 4. REGISTRATION REQUESTS (Admin Review & History)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.registration_requests (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    voter_profile_id UUID NOT NULL REFERENCES public.voter_profiles(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    status verification_status NOT NULL DEFAULT 'pending',
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    reviewed_by UUID REFERENCES public.users(id),
    reviewed_at TIMESTAMPTZ,
    rejection_reason TEXT,
    nadra_reference_id TEXT,
    blockchain_tx_hash TEXT
);

CREATE INDEX IF NOT EXISTS idx_reg_requests_status ON public.registration_requests(status);
CREATE INDEX IF NOT EXISTS idx_reg_requests_user ON public.registration_requests(user_id);

-- ------------------------------------------------------------------------------
-- 5. TRUSTEE ACCOUNTS (Strictly 3 Distinct Non-Admin Accounts)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.trustee_accounts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL UNIQUE REFERENCES public.users(id) ON DELETE CASCADE,
    trustee_slot SMALLINT NOT NULL UNIQUE CHECK (trustee_slot BETWEEN 1 AND 3),
    wallet_address TEXT NOT NULL UNIQUE CHECK (wallet_address ~ '^0x[a-fA-F0-9]{40}$'),
    public_key_hex TEXT NOT NULL,
    shamir_commitment_hash TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ------------------------------------------------------------------------------
-- 6. CANDIDATES
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.candidates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    onchain_candidate_id INTEGER,
    full_name TEXT NOT NULL,
    age INTEGER NOT NULL CHECK (age >= 25),
    party_name TEXT NOT NULL,
    party_slogan TEXT NOT NULL DEFAULT '',
    party_logo_url TEXT,
    photo_url TEXT,
    address TEXT NOT NULL DEFAULT '',
    manifesto TEXT NOT NULL DEFAULT '',
    qualifications TEXT NOT NULL DEFAULT '',
    wallet_address TEXT NOT NULL UNIQUE CHECK (wallet_address ~ '^0x[a-fA-F0-9]{40}$'),
    cnic_blind_index TEXT UNIQUE,
    approval_status verification_status NOT NULL DEFAULT 'pending',
    approved_by UUID REFERENCES public.users(id),
    approved_at TIMESTAMPTZ,
    rejection_reason TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_candidates_status ON public.candidates(approval_status);

-- ------------------------------------------------------------------------------
-- 7. ELECTIONS
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.elections (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    onchain_election_id INTEGER UNIQUE,
    title TEXT NOT NULL,
    subtitle TEXT NOT NULL DEFAULT '',
    description TEXT NOT NULL,
    constituency TEXT NOT NULL DEFAULT 'National',
    rules TEXT NOT NULL DEFAULT '',
    status election_status NOT NULL DEFAULT 'draft',
    current_round SMALLINT NOT NULL DEFAULT 1 CHECK (current_round >= 1),
    max_runoff_rounds SMALLINT NOT NULL DEFAULT 2 CHECK (max_runoff_rounds BETWEEN 1 AND 3),
    max_candidates SMALLINT NOT NULL DEFAULT 8 CHECK (max_candidates BETWEEN 2 AND 8),
    -- Academic Test Mode separate anonymity gates
    min_eligible_voters INTEGER NOT NULL DEFAULT 3 CHECK (min_eligible_voters >= 3),
    min_submitted_ballots INTEGER NOT NULL DEFAULT 3 CHECK (min_submitted_ballots >= 3),
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    election_public_key_hex TEXT,
    chain_id INTEGER NOT NULL DEFAULT 11155111,
    contract_address TEXT,
    created_by UUID REFERENCES public.users(id),
    finalized_at TIMESTAMPTZ,
    void_reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT valid_election_window CHECK (end_time > start_time)
);

CREATE INDEX IF NOT EXISTS idx_elections_status ON public.elections(status);

-- ------------------------------------------------------------------------------
-- 8. ELECTION CANDIDATES (Max 8 Candidates Per Round Enforced via Trigger)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.election_candidates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    election_id UUID NOT NULL REFERENCES public.elections(id) ON DELETE CASCADE,
    candidate_id UUID NOT NULL REFERENCES public.candidates(id) ON DELETE CASCADE,
    round_number SMALLINT NOT NULL DEFAULT 1 CHECK (round_number >= 1),
    ballot_slot SMALLINT NOT NULL CHECK (ballot_slot BETWEEN 0 AND 7),
    is_active_in_round BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (election_id, round_number, candidate_id),
    UNIQUE (election_id, round_number, ballot_slot)
);

CREATE INDEX IF NOT EXISTS idx_ec_election_round ON public.election_candidates(election_id, round_number);

-- ------------------------------------------------------------------------------
-- 9. VOTER ELIGIBILITY (Per Election Snapshot; Candidates Excluded via Trigger)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.voter_eligibility (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    election_id UUID NOT NULL REFERENCES public.elections(id) ON DELETE CASCADE,
    voter_profile_id UUID NOT NULL REFERENCES public.voter_profiles(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    is_eligible BOOLEAN NOT NULL DEFAULT TRUE,
    evt_minted BOOLEAN NOT NULL DEFAULT FALSE,
    evt_tx_hash TEXT,
    snapshot_frozen_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (election_id, voter_profile_id)
);

CREATE INDEX IF NOT EXISTS idx_eligibility_election ON public.voter_eligibility(election_id);

-- ------------------------------------------------------------------------------
-- 10. VOTING AUTHORIZATIONS (One-Time Wallet-Bound Nonce Tokens; Replay Safe)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.voting_authorizations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    election_id UUID NOT NULL REFERENCES public.elections(id) ON DELETE CASCADE,
    round_number SMALLINT NOT NULL DEFAULT 1,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    wallet_address TEXT NOT NULL CHECK (wallet_address ~ '^0x[a-fA-F0-9]{40}$'),
    token_hash TEXT NOT NULL UNIQUE,              -- SHA-256 of one-time bearer token
    nonce TEXT NOT NULL UNIQUE,
    status auth_token_status NOT NULL DEFAULT 'issued',
    expires_at TIMESTAMPTZ NOT NULL,
    consumed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_auth_token_lookup ON public.voting_authorizations(election_id, round_number, user_id);

-- ------------------------------------------------------------------------------
-- 11. VOTER PARTICIPATION (Zero Link to Ballot Choice or Ballot Metadata)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.voter_participation (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    election_id UUID NOT NULL REFERENCES public.elections(id) ON DELETE CASCADE,
    round_number SMALLINT NOT NULL DEFAULT 1,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    participated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    -- Receipt hash is a one-way commitment displayed ONLY to the voter;
    -- it does NOT reveal the chosen candidate.
    receipt_code TEXT NOT NULL,
    UNIQUE (election_id, round_number, user_id)
);

-- ------------------------------------------------------------------------------
-- 12. BALLOT METADATA (STRICTLY ANONYMOUS — NO VOTER ID, NO CANDIDATE ID!)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.ballot_metadata (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    election_id UUID NOT NULL REFERENCES public.elections(id) ON DELETE CASCADE,
    round_number SMALLINT NOT NULL DEFAULT 1,
    ballot_commitment TEXT NOT NULL UNIQUE,       -- keccak256(candidateSlot, salt, electionId, round)
    encrypted_ballot TEXT NOT NULL,               -- AES-256-GCM ciphertext under election threshold key
    ballot_iv TEXT NOT NULL,
    ballot_auth_tag TEXT NOT NULL,
    nullifier_hash TEXT NOT NULL UNIQUE,          -- Prevents double-submission without exposing identity
    receipt_hash TEXT NOT NULL UNIQUE,
    tx_hash TEXT,
    block_number BIGINT,
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ballot_election_round ON public.ballot_metadata(election_id, round_number);

-- ------------------------------------------------------------------------------
-- 13. TRUSTEE TALLY APPROVALS (2-of-3 Threshold Cryptographic Sign-Off)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.trustee_tally_approvals (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    election_id UUID NOT NULL REFERENCES public.elections(id) ON DELETE CASCADE,
    round_number SMALLINT NOT NULL DEFAULT 1,
    trustee_account_id UUID NOT NULL REFERENCES public.trustee_accounts(id) ON DELETE RESTRICT,
    trustee_slot SMALLINT NOT NULL CHECK (trustee_slot BETWEEN 1 AND 3),
    tally_root_hash TEXT NOT NULL,                -- SHA-256 of canonical tally counts
    decryption_share_proof TEXT NOT NULL,         -- Cryptographic share verification proof
    signature_hex TEXT NOT NULL,                  -- Trustee ECDSA / HMAC signature
    submitted_tx_hash TEXT,
    approved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (election_id, round_number, trustee_account_id)
);

CREATE INDEX IF NOT EXISTS idx_trustee_approvals_election ON public.trustee_tally_approvals(election_id, round_number);

-- ------------------------------------------------------------------------------
-- 14. ELECTION RESULTS (Published ONLY after 2-of-3 Quorum & Turnout Gate)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.election_results (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    election_id UUID NOT NULL REFERENCES public.elections(id) ON DELETE CASCADE,
    round_number SMALLINT NOT NULL DEFAULT 1,
    total_eligible_voters INTEGER NOT NULL DEFAULT 0,
    total_submitted_ballots INTEGER NOT NULL DEFAULT 0,
    candidate_tallies JSONB NOT NULL DEFAULT '[]'::JSONB,
    winner_candidate_id UUID REFERENCES public.candidates(id),
    is_tie BOOLEAN NOT NULL DEFAULT FALSE,
    tied_candidate_ids JSONB NOT NULL DEFAULT '[]'::JSONB,
    declared_void BOOLEAN NOT NULL DEFAULT FALSE,
    void_code TEXT,                               -- 'VOID_INSUFFICIENT_TURNOUT' | 'VOID_DEADLOCK_TIE'
    tally_root_hash TEXT,
    trustee_quorum_count SMALLINT NOT NULL DEFAULT 0,
    published_tx_hash TEXT,
    published_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (election_id, round_number)
);

-- ------------------------------------------------------------------------------
-- 15. NOTIFICATIONS & FCM DEVICE TOKENS
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    category notification_category NOT NULL,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    metadata JSONB NOT NULL DEFAULT '{}'::JSONB,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications(user_id, is_read, created_at DESC);

CREATE TABLE IF NOT EXISTS public.fcm_device_tokens (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    device_token TEXT NOT NULL UNIQUE,
    platform TEXT NOT NULL CHECK (platform IN ('android', 'ios', 'web')),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ------------------------------------------------------------------------------
-- 16. OTP VERIFICATIONS (Email Verification & Password Reset)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.otp_verifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    email TEXT NOT NULL,
    purpose TEXT NOT NULL CHECK (purpose IN ('email_verify', 'password_reset', 'login_2fa')),
    code_hash TEXT NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    consumed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_otp_lookup ON public.otp_verifications(email, purpose, expires_at);

-- ------------------------------------------------------------------------------
-- 17. HASH-CHAINED AUDIT LOGS (Tamper-Evident, Never Logs Plaintext CNIC/Votes)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.audit_logs (
    id BIGSERIAL PRIMARY KEY,
    actor_user_id UUID REFERENCES public.users(id),
    actor_role TEXT NOT NULL,
    action TEXT NOT NULL,
    entity_type TEXT NOT NULL,
    entity_id TEXT,
    payload JSONB NOT NULL DEFAULT '{}'::JSONB,
    prev_hash TEXT NOT NULL,
    entry_hash TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_audit_logs_created ON public.audit_logs(created_at DESC);
