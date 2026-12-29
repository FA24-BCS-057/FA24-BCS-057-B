-- ==============================================================================
-- VOTEX — The Future of Digital Democracy
-- Migration 002: Strict Row Level Security (RLS) Policies & Storage Buckets
--
-- SECURITY GUARANTEES:
--   * Every sensitive table enables RLS.
--   * Flutter mobile clients use ONLY anon/user JWT tokens.
--   * Service-role key is strictly restricted to the Backend API.
--   * Nobody (not even admins or trustees) can correlate voter_participation
--     with ballot_metadata choices.
-- ==============================================================================

-- Helper functions reading the current authenticated user's role from public.users
CREATE OR REPLACE FUNCTION public.current_app_user_id()
RETURNS UUID
LANGUAGE SQL STABLE SECURITY DEFINER
AS $$
    SELECT id FROM public.users WHERE auth_user_id = auth.uid() LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.current_app_role()
RETURNS user_role
LANGUAGE SQL STABLE SECURITY DEFINER
AS $$
    SELECT role FROM public.users WHERE auth_user_id = auth.uid() LIMIT 1;
$$;

-- Enable RLS across ALL tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.voter_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.registration_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trustee_accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.candidates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.elections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.election_candidates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.voter_eligibility ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.voting_authorizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.voter_participation ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ballot_metadata ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trustee_tally_approvals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.election_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fcm_device_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.otp_verifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- 1. USERS
CREATE POLICY users_select_self_or_admin ON public.users
    FOR SELECT USING (
        auth_user_id = auth.uid()
        OR public.current_app_role() = 'admin'
    );

CREATE POLICY users_update_self ON public.users
    FOR UPDATE USING (auth_user_id = auth.uid())
    WITH CHECK (auth_user_id = auth.uid());

-- 2. VOTER PROFILES (Voter sees own; Admin reviews without ballot access)
CREATE POLICY voter_profiles_select ON public.voter_profiles
    FOR SELECT USING (
        user_id = public.current_app_user_id()
        OR public.current_app_role() = 'admin'
    );

CREATE POLICY voter_profiles_insert_self ON public.voter_profiles
    FOR INSERT WITH CHECK (user_id = public.current_app_user_id());

-- 3. REGISTRATION REQUESTS
CREATE POLICY reg_requests_select ON public.registration_requests
    FOR SELECT USING (
        user_id = public.current_app_user_id()
        OR public.current_app_role() = 'admin'
    );

CREATE POLICY reg_requests_admin_update ON public.registration_requests
    FOR UPDATE USING (public.current_app_role() = 'admin');

-- 4. TRUSTEE ACCOUNTS (Publicly verifiable non-secret trustee slots)
CREATE POLICY trustee_accounts_select ON public.trustee_accounts
    FOR SELECT USING (TRUE);

CREATE POLICY trustee_accounts_admin_manage ON public.trustee_accounts
    FOR ALL USING (public.current_app_role() = 'admin');

-- 5. CANDIDATES (Approved candidates visible to all; Admin sees all)
CREATE POLICY candidates_select ON public.candidates
    FOR SELECT USING (
        approval_status = 'approved'
        OR user_id = public.current_app_user_id()
        OR public.current_app_role() IN ('admin', 'trustee')
    );

CREATE POLICY candidates_admin_manage ON public.candidates
    FOR ALL USING (public.current_app_role() = 'admin');

-- 6. ELECTIONS & ELECTION CANDIDATES (Publicly readable once scheduled/active)
CREATE POLICY elections_select ON public.elections
    FOR SELECT USING (
        status <> 'draft'
        OR public.current_app_role() IN ('admin', 'trustee')
    );

CREATE POLICY elections_admin_manage ON public.elections
    FOR ALL USING (public.current_app_role() = 'admin');

CREATE POLICY election_candidates_select ON public.election_candidates
    FOR SELECT USING (TRUE);

CREATE POLICY election_candidates_admin_manage ON public.election_candidates
    FOR ALL USING (public.current_app_role() = 'admin');

-- 7. VOTER ELIGIBILITY
CREATE POLICY voter_eligibility_select ON public.voter_eligibility
    FOR SELECT USING (
        user_id = public.current_app_user_id()
        OR public.current_app_role() = 'admin'
    );

-- 8. VOTING AUTHORIZATIONS (Strictly self-read; backend service-role writes)
CREATE POLICY voting_authorizations_select_self ON public.voting_authorizations
    FOR SELECT USING (user_id = public.current_app_user_id());

-- 9. VOTER PARTICIPATION (Voter sees own participation receipt only; Admin gets aggregate counts only)
CREATE POLICY voter_participation_select_self ON public.voter_participation
    FOR SELECT USING (user_id = public.current_app_user_id());

-- 10. BALLOT METADATA (Ciphertexts only; direct client writes FORBIDDEN — backend service-role only)
CREATE POLICY ballot_metadata_read_encrypted_audit ON public.ballot_metadata
    FOR SELECT USING (public.current_app_role() IN ('trustee', 'admin'));

-- 11. TRUSTEE TALLY APPROVALS
CREATE POLICY trustee_approvals_select ON public.trustee_tally_approvals
    FOR SELECT USING (TRUE);

CREATE POLICY trustee_approvals_insert_trustee ON public.trustee_tally_approvals
    FOR INSERT WITH CHECK (public.current_app_role() = 'trustee');

-- 12. ELECTION RESULTS (Publicly auditable once published)
CREATE POLICY election_results_select_public ON public.election_results
    FOR SELECT USING (TRUE);

-- 13. NOTIFICATIONS & FCM TOKENS (Strictly owner-only)
CREATE POLICY notifications_owner_all ON public.notifications
    FOR ALL USING (user_id = public.current_app_user_id());

CREATE POLICY fcm_tokens_owner_all ON public.fcm_device_tokens
    FOR ALL USING (user_id = public.current_app_user_id());

-- 14. OTP VERIFICATIONS (Backend service-role only; zero client access)
CREATE POLICY otp_no_client_access ON public.otp_verifications
    FOR ALL USING (FALSE);

-- 15. AUDIT LOGS (Admin and Trustees read-only; append-only via backend)
CREATE POLICY audit_logs_read_governance ON public.audit_logs
    FOR SELECT USING (public.current_app_role() IN ('admin', 'trustee'));

-- ------------------------------------------------------------------------------
-- SUPABASE STORAGE BUCKETS (Candidate Photos & Party Logos)
-- ------------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
    ('candidate-photos', 'candidate-photos', TRUE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
    ('party-logos', 'party-logos', TRUE, 2097152, ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/svg+xml'])
ON CONFLICT (id) DO NOTHING;

CREATE POLICY storage_public_read ON storage.objects
    FOR SELECT USING (bucket_id IN ('candidate-photos', 'party-logos'));

CREATE POLICY storage_admin_upload ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id IN ('candidate-photos', 'party-logos')
        AND public.current_app_role() = 'admin'
    );
