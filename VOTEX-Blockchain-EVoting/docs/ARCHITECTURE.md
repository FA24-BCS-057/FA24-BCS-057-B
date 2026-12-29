# VOTEX — System Architecture & Reference Audit

## 1. Read-Only Audit of Existing Projects

Both existing directories (`C:\Projects\Voting` and `C:\Projects\E Voting`) were inspected strictly in read-only mode and left completely unmodified.

### A. `C:\Projects\Voting` (Completed Pakistan E-Voting SRS Reference)
- **Approved Smart Contract Architecture**:
  - `E.VotingSystem.sol`: OpenZeppelin UUPS Upgradeable proxy deployed on Ethereum Sepolia (`0x4B767a2856F695Cb1e797879236cfa306B5eC4F0`).
  - `E.VotingToken.sol` (`EVT`): ERC-20 burnable token deployed on Sepolia (`0x80F11925940F0aEF883B03B17fD9A4220aBF4302`), minted (1 EVT) on NADRA voter verification and burned atomically on vote cast.
- **Preserved Strengths**: UUPS upgradeability, single-use EVT token lifecycle, client-side CNIC hashing (`keccak256`), candidate nomination/approval, multi-round runoff support.
- **Identified Gaps Addressed in VOTEX**: Original `castVote(candidateId)` emitted plaintext `VoteCast(voter, candidateId)`, had no 2-of-3 Trustee threshold, no 8-candidate ceiling, no separate `minEligibleVoters` / `minSubmittedBallots` floors, no `DECLARE_VOID` deadlock policy, and no Supabase relational backend.

### B. `C:\Projects\E Voting` (Sovereign Ballot Revision 3.0 Reference)
- **Adopted Governance & Privacy Invariants**:
  - Zero plaintext ballot exposure across events, storage, database, and logs.
  - Hard ceiling of 8 candidates per round (`MAX_CANDIDATES_PER_ROUND = 8`).
  - Three independent non-admin Trustees (`T1 != T2 != T3`, `Admin != Trustee`) with 2-of-3 threshold tally certification.
  - Separate anonymity thresholds (`minEligibleVoters >= 3`, `minSubmittedBallots >= 3`, low-turnout `VOID_INSUFFICIENT_TURNOUT`).
  - Constitutional deadlock policy: `DECLARE_VOID` (`VOID_DEADLOCK_TIE`) after maximum runoff rounds end in a tie.
  - Blind-indexed HMAC + AES-256-GCM CNIC storage & hash-chained audit logs.

---

## 2. Backend Technology Decision

The prompt noted *"Inspect the existing completed project's backend architecture and determine the appropriate implementation. Prefer FastAPI with Python if it is suitable."*

**Inspection Findings:**
1. Both existing projects (`C:\Projects\Voting` and `C:\Projects\E Voting`) use **Node.js + Express + TypeScript + ethers.js v6**.
2. The target workstation has **Node.js v26.7.0 / npm 11.19.0** installed and operational, whereas **Python is not installed** (only the empty WindowsApps Microsoft Store alias exists).

Accordingly, **Node.js + Express + TypeScript** (with Zod schema validation, JWT + Supabase PostgreSQL service-role persistence, OpenAPI 3.0 Swagger UI, rate limiting, Helmet security headers, and Vitest automated testing) was chosen so the backend compiles, executes, and runs full end-to-end cryptographic tests natively on this machine.

---

## 3. High-Level System Architecture

```mermaid
flowchart LR
    subgraph Clients["Shared Flutter 3.24 Codebase"]
        AND["Android Mobile\n(Bottom Nav)"]
        IOS["iOS Mobile\n(Bottom Nav)"]
        WIN["Windows Desktop\n(Sidebar + DataTables)"]
    end

    subgraph Backend["VOTEX Express + TypeScript API (/api/v1)"]
        AUTH["Auth, OTP & RBAC"]
        BALLOT["ECIES Ballot Sealer &\nOne-Time Token Engine"]
        TRUST["2-of-3 GF(256) Shamir\nThreshold Tally Engine"]
        ETH["ethers.js v6 Sepolia\nGateway & Tx Builder"]
        EXT["External Adapters\n(NADRA, Resend, FCM, IPFS, Etherscan)"]
    end

    subgraph Data["Supabase PostgreSQL + Storage"]
        PUB["Users, Voters (Encrypted CNIC),\nCandidates, Elections, RLS"]
        PART["voter_participation\n(Zero Ballot Link)"]
        ANON["ballot_metadata\n(Zero Voter/Candidate Link)"]
    end

    subgraph Chain["Ethereum Sepolia (Chain ID 11155111)"]
        PROXY["VotexElectionSystem\n(UUPS Proxy)"]
        EVT["VotexToken\n(Soulbound Burnable EVT)"]
    end

    Clients -->|HTTPS + Bearer JWT| Backend
    Clients -.->|Anon Key Realtime/Read| Data
    Backend -->|Service Role Key| Data
    Backend --> Chain
    PROXY <--> EVT
```

---

## 4. Database Privacy Separation (`database/migrations/`)

| Table | Contains Voter Identity? | Contains Ballot Choice? | Link Between Them? |
|---|---|---|---|
| `voter_profiles` | Yes (Encrypted CNIC + Blind Index) | Never | None |
| `voter_participation` | Yes (`user_id`, `receipt_code`) | Never | None |
| `ballot_metadata` | **Never** (No `voter_id`, `user_id`, or `wallet`) | Only ECIES ciphertext + commitment | **None** |
| `election_results` | Never | Aggregate counts ONLY (after 2-of-3 quorum) | None |

All 17 tables enforce **Row Level Security (`002_rls_policies.sql`)** and constitutional PostgreSQL triggers (`003_functions_and_triggers.sql`).

---

## 5. Smart Contract Architecture (`contracts/`)

- `VotexToken.sol`: Soulbound ERC-20 Burnable token (`EVT`). Peer-to-peer transfers revert (`TokenTransferRestricted`), preventing vote buying or delegation. Minted exclusively by the UUPS election proxy upon verification and burned atomically on `castSealedBallot`.
- `VotexElectionSystem.sol`: OpenZeppelin v5 UUPS Upgradeable contract enforcing:
  - 3 distinct Trustees (`T1 != T2 != T3`, strictly separate from `owner()`).
  - `MAX_CANDIDATES_PER_ROUND = 8`.
  - `MIN_ANONYMITY_FLOOR = 3` for both `minEligibleVoters` and `minSubmittedBallots`.
  - Candidate-free event `SealedBallotSubmitted(electionId, roundId, receiptHash, ballotCommitment)`.
  - ECDSA-verified `submitTrusteeTallyApproval` requiring 2 distinct Trustees to agree on the exact `tallyRoot` and `counts` summing to `submittedBallots`.
  - Permissionless `finalizeInsufficientTurnout` (`VOID_INSUFFICIENT_TURNOUT`) and automatic tie -> runoff -> irreversible `DECLARE_VOID` (`VOID_DEADLOCK_TIE`).
