-- ==============================================================================
-- VOTEX — The Future of Digital Democracy
-- Migration 003: Database Governance Triggers, Privacy Guards & Analytics Views
-- ==============================================================================

-- 1. Automatic updated_at trigger
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;

DO $$
DECLARE
    tbl TEXT;
BEGIN
    FOREACH tbl IN ARRAY ARRAY['users', 'voter_profiles', 'trustee_accounts', 'candidates', 'elections']
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS trg_%I_updated_at ON public.%I;', tbl, tbl);
        EXECUTE format(
            'CREATE TRIGGER trg_%I_updated_at BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();',
            tbl, tbl
        );
    END LOOP;
END $$;

-- 2. Enforce MAX 8 CANDIDATES PER ROUND at the database level
CREATE OR REPLACE FUNCTION public.enforce_max_8_candidates_per_round()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    current_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO current_count
    FROM public.election_candidates
    WHERE election_id = NEW.election_id
      AND round_number = NEW.round_number
      AND is_active_in_round = TRUE;

    IF current_count >= 8 THEN
        RAISE EXCEPTION 'MAX_CANDIDATES_EXCEEDED: Maximum 8 candidates permitted per election round.';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_max_8_candidates ON public.election_candidates;
CREATE TRIGGER trg_max_8_candidates
    BEFORE INSERT ON public.election_candidates
    FOR EACH ROW EXECUTE FUNCTION public.enforce_max_8_candidates_per_round();

-- 3. Enforce CANDIDATE CANNOT VOTE IN OWN ELECTION
CREATE OR REPLACE FUNCTION public.enforce_candidate_not_voter_in_own_election()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    is_own_candidate BOOLEAN;
BEGIN
    SELECT EXISTS (
        SELECT 1
        FROM public.election_candidates ec
        JOIN public.candidates c ON c.id = ec.candidate_id
        JOIN public.voter_profiles vp ON vp.id = NEW.voter_profile_id
        WHERE ec.election_id = NEW.election_id
          AND (c.user_id = NEW.user_id OR LOWER(c.wallet_address) = LOWER(vp.wallet_address))
    ) INTO is_own_candidate;

    IF is_own_candidate THEN
        RAISE EXCEPTION 'CONFLICT_OF_INTEREST: A candidate cannot be eligible to vote in their own election.';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_candidate_cannot_vote ON public.voter_eligibility;
CREATE TRIGGER trg_candidate_cannot_vote
    BEFORE INSERT OR UPDATE ON public.voter_eligibility
    FOR EACH ROW EXECUTE FUNCTION public.enforce_candidate_not_voter_in_own_election();

-- 4. Enforce STRICT ADMIN != TRUSTEE SEPARATION (3 Separate Trustee Accounts)
CREATE OR REPLACE FUNCTION public.enforce_trustee_role_separation()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    target_role user_role;
BEGIN
    SELECT role INTO target_role FROM public.users WHERE id = NEW.user_id;
    IF target_role IS NULL OR target_role <> 'trustee' THEN
        RAISE EXCEPTION 'ROLE_SEPARATION_VIOLATION: Trustee account must belong to a user with role=trustee (never admin).';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_trustee_separation ON public.trustee_accounts;
CREATE TRIGGER trg_trustee_separation
    BEFORE INSERT OR UPDATE ON public.trustee_accounts
    FOR EACH ROW EXECUTE FUNCTION public.enforce_trustee_role_separation();

-- 5. Enforce 2-OF-3 TRUSTEE QUORUM BEFORE PUBLISHING NON-VOID RESULTS
CREATE OR REPLACE FUNCTION public.enforce_trustee_quorum_on_results()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.declared_void = FALSE AND NEW.trustee_quorum_count < 2 THEN
        RAISE EXCEPTION 'INSUFFICIENT_TRUSTEE_QUORUM: At least 2 of 3 independent trustees must approve tally publication.';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_results_quorum ON public.election_results;
CREATE TRIGGER trg_results_quorum
    BEFORE INSERT OR UPDATE ON public.election_results
    FOR EACH ROW EXECUTE FUNCTION public.enforce_trustee_quorum_on_results();

-- 6. Privacy-Safe Aggregate Dashboard Statistics View (Zero Ballot Choice Exposure)
CREATE OR REPLACE VIEW public.v_election_turnout_summary AS
SELECT
    e.id AS election_id,
    e.title,
    e.status,
    e.current_round,
    e.min_eligible_voters,
    e.min_submitted_ballots,
    (SELECT COUNT(*) FROM public.voter_eligibility ve WHERE ve.election_id = e.id AND ve.is_eligible = TRUE) AS eligible_voters_count,
    (SELECT COUNT(*) FROM public.ballot_metadata bm WHERE bm.election_id = e.id AND bm.round_number = e.current_round) AS submitted_ballots_count,
    (SELECT COUNT(*) FROM public.trustee_tally_approvals tta WHERE tta.election_id = e.id AND tta.round_number = e.current_round) AS trustee_approvals_count
FROM public.elections e;
