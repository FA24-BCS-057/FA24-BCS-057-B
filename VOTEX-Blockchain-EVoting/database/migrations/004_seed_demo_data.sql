-- ==============================================================================
-- VOTEX — The Future of Digital Democracy
-- Migration 004: Reference Demo Seed Data (Sandbox Testing Only)
-- All CNIC values are synthetic sandbox hashes; passwords are bcrypt placeholders
-- overridden when provisioning accounts via Supabase Auth / Backend seed script.
-- ==============================================================================

-- 1. Seed Governance Accounts (1 Admin, 3 Independent Trustees)
INSERT INTO public.users (id, email, full_name, phone, role, status, email_verified, wallet_address)
VALUES
    ('10000000-0000-0000-0000-000000000001', 'admin@votex.civic', 'Chief Election Commissioner', '+92-51-9201100', 'admin', 'active', TRUE, '0x8A92eE482620685d24Ea0DB581677e9379Cd2390'),
    ('10000000-0000-0000-0000-000000000011', 'trustee1@votex.civic', 'Justice Ayesha Siddiqui (Trustee 1)', '+92-51-9201101', 'trustee', 'active', TRUE, '0x1111111111111111111111111111111111111101'),
    ('10000000-0000-0000-0000-000000000012', 'trustee2@votex.civic', 'Dr. Tariq Mehmood (Trustee 2)', '+92-51-9201102', 'trustee', 'active', TRUE, '0x2222222222222222222222222222222222222202'),
    ('10000000-0000-0000-0000-000000000013', 'trustee3@votex.civic', 'Prof. Sanaullah Khan (Trustee 3)', '+92-51-9201103', 'trustee', 'active', TRUE, '0x3333333333333333333333333333333333333303')
ON CONFLICT (email) DO NOTHING;

INSERT INTO public.trustee_accounts (user_id, trustee_slot, wallet_address, public_key_hex, is_active)
VALUES
    ('10000000-0000-0000-0000-000000000011', 1, '0x1111111111111111111111111111111111111101', '0x04a1b2c3d4e5f601', TRUE),
    ('10000000-0000-0000-0000-000000000012', 2, '0x2222222222222222222222222222222222222202', '0x04a1b2c3d4e5f602', TRUE),
    ('10000000-0000-0000-0000-000000000013', 3, '0x3333333333333333333333333333333333333303', '0x04a1b2c3d4e5f603', TRUE)
ON CONFLICT (trustee_slot) DO NOTHING;

-- 2. Seed Approved Candidates
INSERT INTO public.candidates (id, full_name, age, party_name, party_slogan, address, manifesto, qualifications, wallet_address, approval_status, approved_by, approved_at, is_active)
VALUES
    ('20000000-0000-0000-0000-000000000001', 'Dr. Zafar Iqbal', 48, 'Civic Renewal Alliance', 'Transparency First, Progress Always', 'Sector F-7, Islamabad', 'Digital governance, open education funding, and verifiable public infrastructure.', 'PhD Public Policy, Former Municipal Reform Lead', '0xC000000000000000000000000000000000000001', 'approved', '10000000-0000-0000-0000-000000000001', NOW(), TRUE),
    ('20000000-0000-0000-0000-000000000002', 'Barrister Fatima Noor', 41, 'Justice & Unity Front', 'Law, Dignity, Opportunity', 'Gulberg III, Lahore', 'Judicial modernization, clean energy transition, and youth entrepreneurship.', 'LL.M Constitutional Law, High Court Advocate', '0xC000000000000000000000000000000000000002', 'approved', '10000000-0000-0000-0000-000000000001', NOW(), TRUE),
    ('20000000-0000-0000-0000-000000000003', 'Engr. Bilal Qureshi', 45, 'Future Tech Democratic Party', 'Smart Cities, Empowered Citizens', 'Clifton Block 5, Karachi', 'Broadband access for all districts, solar micro-grids, and healthcare digitization.', 'MSc Systems Engineering, Civic Infrastructure Architect', '0xC000000000000000000000000000000000000003', 'approved', '10000000-0000-0000-0000-000000000001', NOW(), TRUE),
    ('20000000-0000-0000-0000-000000000004', 'Prof. Hina Shahzad', 52, 'Green Horizon Coalition', 'Clean Air, Fair Economy', 'University Town, Peshawar', 'Climate resilience, agricultural innovation, and universal primary schooling.', 'MPhil Environmental Economics, University Dean', '0xC000000000000000000000000000000000000004', 'approved', '10000000-0000-0000-0000-000000000001', NOW(), TRUE)
ON CONFLICT (wallet_address) DO NOTHING;

-- 3. Seed Sample Active Election
INSERT INTO public.elections (id, title, subtitle, description, constituency, rules, status, current_round, max_runoff_rounds, max_candidates, min_eligible_voters, min_submitted_ballots, start_time, end_time, chain_id, contract_address, created_by)
VALUES
    ('30000000-0000-0000-0000-000000000001',
     'National Civic Assembly General Election 2026',
     'Constituency NA-01 — Blockchain Verified Ballot',
     'Official privacy-preserving electronic election governed by Ethereum Sepolia smart contracts, single-use EVT ballot authorization, and 2-of-3 independent trustee tally release.',
     'NA-01 Federal Capital',
     '1. Verified voters receive 1 single-use EVT authorization token per round.\n2. Maximum 8 approved candidates per round.\n3. Ballot choices are cryptographically sealed; neither Admin nor Trustees can view individual votes.\n4. Results unlock only after voting closes, minimum turnout threshold is met, and 2-of-3 Trustees sign the tally.\n5. Ties proceed to runoff; deadlock after max runoff rounds triggers DECLARE_VOID.',
     'active', 1, 2, 8, 3, 3,
     NOW() - INTERVAL '1 hour', NOW() + INTERVAL '48 hours',
     11155111, '0x4B767a2856F695Cb1e797879236cfa306B5eC4F0',
     '10000000-0000-0000-0000-000000000001')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.election_candidates (election_id, candidate_id, round_number, ballot_slot, is_active_in_round)
VALUES
    ('30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 1, 0, TRUE),
    ('30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002', 1, 1, TRUE),
    ('30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000003', 1, 2, TRUE),
    ('30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000004', 1, 3, TRUE)
ON CONFLICT (election_id, round_number, candidate_id) DO NOTHING;
