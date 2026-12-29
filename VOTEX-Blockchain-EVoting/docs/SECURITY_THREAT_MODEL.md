# VOTEX — Security Architecture & Threat Model

> **IMPORTANT GOVERNANCE DISCLAIMER**: VOTEX is engineered to high cryptographic and software-engineering standards for academic, institutional, and pilot digital elections. **It must NOT be deployed for binding national or governmental elections without independent cryptographic, formal verification, penetration testing, and statutory legal audits.**

---

## 1. Cryptographic Privacy Design

1. **CNIC Data Protection (At Rest & In Logs)**:
   - Plaintext CNIC numbers are normalized (`XXXXX-XXXXXXX-X`), immediately converted to an **HMAC-SHA256 blind index** (`cnic_blind_index`) for duplicate detection, encrypted with **AES-256-GCM** (`cnic_encrypted`) for authorized compliance storage, and hashed with `keccak256` for on-chain verification.
   - The structured logger (`backend/src/utils/logger.ts`) automatically redacts any sensitive key (`cnic`, `password`, `token`, `candidateId`, `shareHex`, `otp`) and regex-strips any `XXXXX-XXXXXXX-X` pattern.

2. **Ballot Secrecy (X25519 ECIES + 2-of-3 GF(256) Shamir Secret Sharing)**:
   - Upon election creation, a fresh **X25519** asymmetric keypair is generated.
   - The private key is immediately split via **information-theoretic 2-of-3 Shamir Secret Sharing over GF(256)** into 3 shares assigned to the 3 independent non-admin Trustees, and the raw private key buffer is zero-filled (`privDer.fill(0)`). Only the public key is stored on the election.
   - Each ballot is sealed with an **ephemeral X25519 keypair + HKDF-SHA256 + AES-256-GCM** (with AAD binding `electionId:roundNumber`) and a `keccak256` commitment.
   - Neither Administrators nor any single Trustee can decrypt any ballot.
   - Upon voting close AND `submittedBallots >= minSubmittedBallots`, once **2 distinct Trustees** submit valid signed approvals, the key is transiently reconstructed in RAM, anonymous shuffled `ballot_metadata` records are decrypted, commitments are verified, aggregate counts are computed, and the key buffer is immediately wiped.

3. **Identity-to-Ballot Separation**:
   - `voter_participation` stores `(election_id, round_number, user_id, receipt_code)` — ZERO candidate choice, ZERO `ballot_metadata.id`.
   - `ballot_metadata` stores `(election_id, round_number, ballot_commitment, encrypted_ballot, nullifier_hash, receipt_hash)` — ZERO `user_id`, ZERO `voter_id`, ZERO `wallet_address`, ZERO plaintext `candidate_id`.
   - Confirmation API responses, push notifications, and Voter Dashboard voting history NEVER reveal the voter's candidate choice.

---

## 2. Threat Model Matrix

| # | Threat Vector | Mitigation Implemented | Verified By |
|---|---|---|---|
| T1 | **Duplicate Voting / Sybil Attack** | One-person-one-vote CNIC blind index + 1 soulbound EVT minted & burned atomically + `hasVotedInRound` + `usedNullifiers` | Hardhat + Vitest |
| T2 | **Replay Attack on Voting Request** | Single-use 5-minute wallet-bound authorization token (`voting_authorizations` / `consumedAuthTokens`) marked `consumed` atomically | Hardhat + Vitest |
| T3 | **Rogue Admin Inspecting Votes** | Zero voter-to-ballot DB relation; ECIES encryption; Admin RBAC blocked from `/trustee/*`; smart contract enforces `Admin != Trustee` | Hardhat + Vitest + SQL RLS |
| T4 | **Single Rogue Trustee Releasing Results Early or Alone** | Early tally blocked until `endTime` passes; 1st Trustee approval returns `202 Accepted` only; 2nd independent Trustee required (`TRUSTEE_THRESHOLD = 2`) | Hardhat + Vitest |
| T5 | **Deanonymization via Low Turnout (1–2 Voters)** | Academic Test Mode enforces `minEligibleVoters >= 3` at start AND `minSubmittedBallots >= 3` before decryption; low-turnout rounds lock permanently undecrypted as `VOID_INSUFFICIENT_TURNOUT` | Hardhat + Vitest |
| T6 | **Candidate Voting in Own Election** | Blocked by PostgreSQL trigger (`trg_candidate_cannot_vote`), Backend eligibility & authorization checks, and Solidity `require(!isCandidateWallet[msg.sender])` | Hardhat + SQL + API |
| T7 | **Ballot Stuffing via Excess Candidates** | Hard `MAX_CANDIDATES_PER_ROUND = 8` enforced in SQL trigger, Backend API, Solidity contract, and Flutter UI | Hardhat + Vitest |
| T8 | **Arbitrary Winner Declaration on Tie** | Automatic runoff round with only tied candidates; deadlock after `maxRunoffRounds` executes irreversible `DECLARE_VOID` (`VOID_DEADLOCK_TIE`, `winnerId = 0`) | Hardhat + Vitest |
| T9 | **Secret Exposure in Mobile App** | Supabase `service_role` key, JWT signing secret, CNIC AES key, and Deployer/Admin/Trustee private keys are strictly excluded from `mobile/` | Architecture & `.env.example` |
| T10 | **Audit Log Tampering** | Append-only SHA-256 hash-chained `audit_logs` (`entry_hash = SHA256(prev_hash | payload)`) | Backend Audit Engine |
