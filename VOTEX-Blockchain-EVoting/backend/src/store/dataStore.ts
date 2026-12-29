import bcrypt from "bcryptjs";
import fs from "fs";
import path from "path";
import { createClient, SupabaseClient } from "@supabase/supabase-js";
import { v4 as uuidv4 } from "uuid";
import { env, isSupabaseConfigured } from "../config/env";
import {
  computeAuditHash,
  computeOnchainCnicHash,
  encryptCnic,
  generateElectionThresholdKeys,
  hashCnicBlindIndex,
  maskCnicLast4,
  normalizeCnic,
} from "../crypto/security";
import {
  AuditLogEntry,
  BallotMetadata,
  BiometricStepUpToken,
  Candidate,
  Election,
  ElectionCandidate,
  ElectionResult,
  KycAdminReviewRecord,
  KycAttemptRecord,
  KycDocumentRecord,
  KycOtpChallenge,
  KycVerificationRecord,
  NotificationCategory,
  NotificationItem,
  OtpVerification,
  RegistrationRequest,
  TrusteeAccount,
  TrusteeElectionShare,
  TrusteeTallyApproval,
  User,
  VoterEligibility,
  VoterParticipation,
  VoterProfile,
  VotingAuthorization,
} from "../models/types";
import { logger } from "../utils/logger";

/**
 * VOTEX DataStore:
 * - Connects to Supabase PostgreSQL via service-role client whenever SUPABASE_URL
 *   and SUPABASE_SERVICE_ROLE_KEY are configured (syncing writes & reads).
 * - Maintains an authoritative local relational store for zero-credential sandbox
 *   development and deterministic end-to-end automated testing.
 */
export class VotexDataStore {
  public supabase: SupabaseClient | null = null;
  public persistenceMode: "supabase" | "local_persistent_db" | "sandbox_memory" = "local_persistent_db";
  private readonly dbFilePath = path.resolve(process.cwd(), "data", "votex_db.json");

  public users = new Map<string, User>();
  public voterProfiles = new Map<string, VoterProfile>();
  public registrationRequests = new Map<string, RegistrationRequest>();
  public trustees = new Map<string, TrusteeAccount>();
  public trusteeElectionShares: TrusteeElectionShare[] = [];
  public candidates = new Map<string, Candidate>();
  public elections = new Map<string, Election>();
  public electionCandidates: ElectionCandidate[] = [];
  public voterEligibility: VoterEligibility[] = [];
  public votingAuthorizations = new Map<string, VotingAuthorization>();
  public voterParticipation: VoterParticipation[] = [];
  public ballotMetadata: BallotMetadata[] = []; // STRICTLY ANONYMOUS
  public trusteeApprovals: TrusteeTallyApproval[] = [];
  public electionResults: ElectionResult[] = [];
  public notifications: NotificationItem[] = [];
  public fcmTokens = new Map<string, { userId: string; platform: string }>();
  public otpVerifications: OtpVerification[] = [];
  public auditLogs: AuditLogEntry[] = [];

  // Enterprise Multi-Layer KYC Stores (Strictly separated from ballot_metadata)
  public kycVerifications = new Map<string, KycVerificationRecord>(); // keyed by userId
  public kycOtpChallenges: KycOtpChallenge[] = [];
  public kycDocuments = new Map<string, KycDocumentRecord>(); // keyed by docId
  public kycAttempts: KycAttemptRecord[] = [];
  public kycAdminReviews: KycAdminReviewRecord[] = [];
  public biometricStepUpTokens = new Map<string, BiometricStepUpToken>();

  constructor() {
    if (isSupabaseConfigured()) {
      this.supabase = createClient(env.supabaseUrl, env.supabaseServiceRoleKey, {
        auth: { persistSession: false, autoRefreshToken: false },
      });
      this.persistenceMode = "supabase";
      logger.info("Supabase PostgreSQL service-role client initialized");
    } else if (process.env.NODE_ENV === "test") {
      this.persistenceMode = "sandbox_memory";
    } else {
      this.persistenceMode = "local_persistent_db";
      logger.info("Persistent local VOTEX database active", { path: this.dbFilePath });
    }

    if (process.env.NODE_ENV !== "test" && this.loadFromDisk()) {
      logger.info("Loaded persisted VOTEX database snapshot from disk", {
        users: this.users.size,
        elections: this.elections.size,
        ballots: this.ballotMetadata.length,
      });
    } else {
      this.seedDefaults();
      this.saveToDisk();
    }
  }

  public saveToDisk(): void {
    if (process.env.NODE_ENV === "test") return;
    try {
      const dir = path.dirname(this.dbFilePath);
      if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
      const snapshot = {
        schemaVersion: 2,
        savedAt: new Date().toISOString(),
        users: Array.from(this.users.entries()),
        voterProfiles: Array.from(this.voterProfiles.entries()),
        registrationRequests: Array.from(this.registrationRequests.entries()),
        trustees: Array.from(this.trustees.entries()),
        trusteeElectionShares: this.trusteeElectionShares,
        candidates: Array.from(this.candidates.entries()),
        elections: Array.from(this.elections.entries()),
        electionCandidates: this.electionCandidates,
        voterEligibility: this.voterEligibility,
        votingAuthorizations: Array.from(this.votingAuthorizations.entries()),
        voterParticipation: this.voterParticipation,
        ballotMetadata: this.ballotMetadata,
        trusteeApprovals: this.trusteeApprovals,
        electionResults: this.electionResults,
        notifications: this.notifications,
        fcmTokens: Array.from(this.fcmTokens.entries()),
        otpVerifications: this.otpVerifications,
        auditLogs: this.auditLogs,
        kycVerifications: Array.from(this.kycVerifications.entries()),
        kycOtpChallenges: this.kycOtpChallenges,
        kycDocuments: Array.from(this.kycDocuments.entries()),
        kycAttempts: this.kycAttempts,
        kycAdminReviews: this.kycAdminReviews,
        biometricStepUpTokens: Array.from(this.biometricStepUpTokens.entries()),
      };
      const tmpPath = `${this.dbFilePath}.tmp`;
      fs.writeFileSync(tmpPath, JSON.stringify(snapshot, null, 2), "utf8");
      fs.renameSync(tmpPath, this.dbFilePath);
    } catch (err) {
      logger.error("Failed to persist VOTEX database snapshot", { error: String(err) });
    }
  }

  private loadFromDisk(): boolean {
    try {
      if (!fs.existsSync(this.dbFilePath)) return false;
      const raw = fs.readFileSync(this.dbFilePath, "utf8");
      const snap = JSON.parse(raw) as Record<string, unknown>;
      if (!Array.isArray(snap.users) || snap.users.length === 0) return false;
      this.users = new Map(snap.users as [string, User][]);
      this.voterProfiles = new Map((snap.voterProfiles as [string, VoterProfile][]) || []);
      this.registrationRequests = new Map((snap.registrationRequests as [string, RegistrationRequest][]) || []);
      this.trustees = new Map((snap.trustees as [string, TrusteeAccount][]) || []);
      this.trusteeElectionShares = (snap.trusteeElectionShares as TrusteeElectionShare[]) || [];
      this.candidates = new Map((snap.candidates as [string, Candidate][]) || []);
      this.elections = new Map((snap.elections as [string, Election][]) || []);
      this.electionCandidates = (snap.electionCandidates as ElectionCandidate[]) || [];
      this.voterEligibility = (snap.voterEligibility as VoterEligibility[]) || [];
      this.votingAuthorizations = new Map((snap.votingAuthorizations as [string, VotingAuthorization][]) || []);
      this.voterParticipation = (snap.voterParticipation as VoterParticipation[]) || [];
      this.ballotMetadata = (snap.ballotMetadata as BallotMetadata[]) || [];
      this.trusteeApprovals = (snap.trusteeApprovals as TrusteeTallyApproval[]) || [];
      this.electionResults = (snap.electionResults as ElectionResult[]) || [];
      this.notifications = (snap.notifications as NotificationItem[]) || [];
      this.fcmTokens = new Map((snap.fcmTokens as [string, { userId: string; platform: string }][]) || []);
      this.otpVerifications = (snap.otpVerifications as OtpVerification[]) || [];
      this.auditLogs = (snap.auditLogs as AuditLogEntry[]) || [];
      this.kycVerifications = new Map((snap.kycVerifications as [string, KycVerificationRecord][]) || []);
      this.kycOtpChallenges = (snap.kycOtpChallenges as KycOtpChallenge[]) || [];
      this.kycDocuments = new Map((snap.kycDocuments as [string, KycDocumentRecord][]) || []);
      this.kycAttempts = (snap.kycAttempts as KycAttemptRecord[]) || [];
      this.kycAdminReviews = (snap.kycAdminReviews as KycAdminReviewRecord[]) || [];
      this.biometricStepUpTokens = new Map((snap.biometricStepUpTokens as [string, BiometricStepUpToken][]) || []);
      return true;
    } catch (err) {
      logger.warn("Could not load persisted DB snapshot; reseeding defaults", { error: String(err) });
      return false;
    }
  }

  public resetForTests() {
    this.users.clear();
    this.voterProfiles.clear();
    this.registrationRequests.clear();
    this.trustees.clear();
    this.trusteeElectionShares = [];
    this.candidates.clear();
    this.elections.clear();
    this.electionCandidates = [];
    this.voterEligibility = [];
    this.votingAuthorizations.clear();
    this.voterParticipation = [];
    this.ballotMetadata = [];
    this.trusteeApprovals = [];
    this.electionResults = [];
    this.notifications = [];
    this.fcmTokens.clear();
    this.otpVerifications = [];
    this.auditLogs = [];
    this.kycVerifications.clear();
    this.kycOtpChallenges = [];
    this.kycDocuments.clear();
    this.kycAttempts = [];
    this.kycAdminReviews = [];
    this.biometricStepUpTokens.clear();
    this.seedDefaults();
  }

  private seedDefaults() {
    const now = new Date().toISOString();
    const adminHash = bcrypt.hashSync("Admin@Votex2026!", 8);
    const trusteeHash = bcrypt.hashSync("Trustee@Votex2026!", 8);
    const voterHash = bcrypt.hashSync("Voter@Votex2026!", 8);

    // 1. Admin Account
    const admin: User = {
      id: "10000000-0000-0000-0000-000000000001",
      email: "admin@votex.civic",
      passwordHash: adminHash,
      fullName: "Chief Election Commissioner",
      phone: "+92-51-9201100",
      role: "admin",
      status: "active",
      emailVerified: true,
      walletAddress: "0x8A92eE482620685d24Ea0DB581677e9379Cd2390",
      createdAt: now,
      updatedAt: now,
    };
    this.users.set(admin.id, admin);

    // 2. Three Independent Non-Admin Trustees (T1 != T2 != T3)
    const trusteeSpecs: Array<{
      id: string;
      slot: 1 | 2 | 3;
      email: string;
      name: string;
      wallet: string;
    }> = [
      {
        id: "10000000-0000-0000-0000-000000000011",
        slot: 1,
        email: "trustee1@votex.civic",
        name: "Justice Ayesha Siddiqui",
        wallet: "0x1111111111111111111111111111111111111101",
      },
      {
        id: "10000000-0000-0000-0000-000000000012",
        slot: 2,
        email: "trustee2@votex.civic",
        name: "Dr. Tariq Mehmood",
        wallet: "0x2222222222222222222222222222222222222202",
      },
      {
        id: "10000000-0000-0000-0000-000000000013",
        slot: 3,
        email: "trustee3@votex.civic",
        name: "Prof. Sanaullah Khan",
        wallet: "0x3333333333333333333333333333333333333303",
      },
    ];

    for (const ts of trusteeSpecs) {
      this.users.set(ts.id, {
        id: ts.id,
        email: ts.email,
        passwordHash: trusteeHash,
        fullName: ts.name,
        phone: `+92-51-920110${ts.slot}`,
        role: "trustee",
        status: "active",
        emailVerified: true,
        walletAddress: ts.wallet,
        createdAt: now,
        updatedAt: now,
      });
      const tAcc: TrusteeAccount = {
        id: `trustee-acc-${ts.slot}`,
        userId: ts.id,
        trusteeSlot: ts.slot,
        walletAddress: ts.wallet,
        publicKeyHex: `0x04votex_trustee_pubkey_slot_${ts.slot}`,
        isActive: true,
        createdAt: now,
      };
      this.trustees.set(tAcc.id, tAcc);
    }

    // 3. Three Verified Demo Voters (Meeting minEligibleVoters >= 3 for Academic Test Mode)
    const demoVoters = [
      {
        id: "10000000-0000-0000-0000-000000000101",
        email: "voter1@votex.civic",
        name: "Hamza Abdullah",
        cnic: "99999-1000001-1",
        age: 26,
        wallet: "0x70997970C51812dc3A010C7d01b50e0d17dc79C8",
        status: "approved" as const,
      },
      {
        id: "10000000-0000-0000-0000-000000000102",
        email: "voter2@votex.civic",
        name: "Amina Farooq",
        cnic: "99999-1000002-2",
        age: 29,
        wallet: "0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC",
        status: "approved" as const,
      },
      {
        id: "10000000-0000-0000-0000-000000000103",
        email: "voter3@votex.civic",
        name: "Usman Tariq",
        cnic: "99999-1000003-3",
        age: 34,
        wallet: "0x90F79bf6EB2c4f870365E785982E1f101E93b906",
        status: "approved" as const,
      },
      {
        id: "10000000-0000-0000-0000-000000000104",
        email: "pending.voter@votex.civic",
        name: "Zainab Malik",
        cnic: "99999-1000004-4",
        age: 22,
        wallet: "0x15d34AAf54267DB7D7c367839AAf71A00a2C6A65",
        status: "pending" as const,
      },
    ];

    for (const dv of demoVoters) {
      const normalized = normalizeCnic(dv.cnic);
      this.users.set(dv.id, {
        id: dv.id,
        email: dv.email,
        passwordHash: voterHash,
        fullName: dv.name,
        phone: "+92-300-5550100",
        role: "voter",
        status: "active",
        emailVerified: true,
        walletAddress: dv.wallet,
        createdAt: now,
        updatedAt: now,
      });

      const vp: VoterProfile = {
        id: `vp-${dv.id.slice(-3)}`,
        userId: dv.id,
        cnicBlindIndex: hashCnicBlindIndex(normalized),
        cnicEncrypted: encryptCnic(normalized),
        cnicMasked: maskCnicLast4(normalized),
        onchainCnicHash: computeOnchainCnicHash(normalized),
        age: dv.age,
        constituency: "NA-01 Federal Capital",
        address: "Islamabad, Pakistan",
        walletAddress: dv.wallet,
        verificationStatus: dv.status,
        nadraAdapter: "SANDBOX_MOCK",
        nadraReferenceId: `SBX-NADRA-${dv.id.slice(-3)}`,
        nadraVerifiedAt: dv.status === "approved" ? now : undefined,
        evtTokenBalance: dv.status === "approved" ? "1000000000000000000" : "0",
        onchainRegistered: true,
        onchainVerified: dv.status === "approved",
        createdAt: now,
        updatedAt: now,
      };
      this.voterProfiles.set(vp.id, vp);

      this.registrationRequests.set(`req-${vp.id}`, {
        id: `req-${vp.id}`,
        voterProfileId: vp.id,
        userId: dv.id,
        status: dv.status,
        submittedAt: now,
        reviewedBy: dv.status === "approved" ? admin.id : undefined,
        reviewedAt: dv.status === "approved" ? now : undefined,
        nadraReferenceId: vp.nadraReferenceId,
      });

      const isApproved = dv.status === "approved";
      const suffix = dv.id.slice(-3);
      this.kycVerifications.set(dv.id, {
        id: `kyc-${suffix}`,
        userId: dv.id,
        voterProfileId: vp.id,
        registrationReference: `VTX-KYC-2026-${suffix}`,
        state: isApproved ? "APPROVED" : "MANUAL_REVIEW",
        mobileStatus: "verified",
        mobileE164BlindIndex: hashCnicBlindIndex(`+923005550${suffix}`),
        mobileMasked: `+92 300 ***0${suffix}`,
        mobileVerifiedAt: now,
        mobileProvider: "SMS_SANDBOX",
        mobileProviderRef: `SBX-SMS-SEED-${suffix}`,
        emailStatus: "verified",
        emailVerifiedAt: now,
        emailProvider: "EMAIL_SANDBOX",
        emailProviderRef: `SBX-MAIL-SEED-${suffix}`,
        cnicStatus: isApproved ? "manual_review" : "document_submitted",
        cnicFormatValid: true,
        cnicDocumentSubmittedAt: now,
        cnicProvider: "NADRA_UNCONFIGURED_MANUAL_REVIEW",
        cnicProviderStatus: isApproved ? "ADMIN_MANUAL_VERIFIED" : "AWAITING_OFFICIAL_OR_MANUAL_REVIEW",
        cnicProviderRef: vp.nadraReferenceId,
        faceStatus: isApproved ? "manual_review" : "provider_unconfigured",
        livenessStatus: isApproved ? "manual_review" : "provider_unconfigured",
        faceProvider: "FACE_PROVIDER_UNCONFIGURED",
        faceProviderRef: `FACE-SEED-${suffix}`,
        biometricStatus: isApproved ? "enabled" : "not_enrolled",
        biometricMethod: isApproved ? "fingerprint" : "none",
        biometricPlatform: isApproved ? "android" : undefined,
        biometricEnrolledAt: isApproved ? now : undefined,
        consentAccepted: true,
        consentVersion: "v1.0-2026",
        consentAcceptedAt: now,
        isFlagged: false,
        additionalDocsRequested: false,
        adminReviewedBy: isApproved ? admin.id : undefined,
        adminReviewedAt: isApproved ? now : undefined,
        adminDecisionReason: isApproved
          ? "Seeded sandbox academic test voter (manual review approval)."
          : undefined,
        createdAt: now,
        updatedAt: now,
      });
    }

    // 4. Four Approved Candidates
    const candSpecs = [
      {
        id: "20000000-0000-0000-0000-000000000001",
        fullName: "Dr. Zafar Iqbal",
        age: 48,
        partyName: "Civic Renewal Alliance",
        partySlogan: "Transparency First, Progress Always",
        address: "Sector F-7/2, Islamabad",
        manifesto: "Open civic budgets, digital education equity, and auditable public infrastructure.",
        qualifications: "PhD Public Policy, Former Municipal Reform Director",
        wallet: "0xC000000000000000000000000000000000000001",
      },
      {
        id: "20000000-0000-0000-0000-000000000002",
        fullName: "Barrister Fatima Noor",
        age: 41,
        partyName: "Justice & Unity Front",
        partySlogan: "Law, Dignity, Opportunity",
        address: "Gulberg III, Lahore",
        manifesto: "Judicial digitization, renewable energy grids, and SME innovation grants.",
        qualifications: "LL.M Constitutional Law, High Court Advocate",
        wallet: "0xC000000000000000000000000000000000000002",
      },
      {
        id: "20000000-0000-0000-0000-000000000003",
        fullName: "Engr. Bilal Qureshi",
        age: 45,
        partyName: "Future Tech Democratic Party",
        partySlogan: "Smart Cities, Empowered Citizens",
        address: "Clifton Block 5, Karachi",
        manifesto: "Universal fiber broadband, solar community microgrids, and e-health centers.",
        qualifications: "MSc Systems Engineering, Civic Infrastructure Architect",
        wallet: "0xC000000000000000000000000000000000000003",
      },
      {
        id: "20000000-0000-0000-0000-000000000004",
        fullName: "Prof. Hina Shahzad",
        age: 52,
        partyName: "Green Horizon Coalition",
        partySlogan: "Clean Air, Fair Economy",
        address: "University Town, Peshawar",
        manifesto: "Climate-resilient agriculture, urban forestry, and universal STEM schools.",
        qualifications: "MPhil Environmental Economics, University Dean",
        wallet: "0xC000000000000000000000000000000000000004",
      },
    ];

    for (let i = 0; i < candSpecs.length; i++) {
      const c = candSpecs[i];
      this.candidates.set(c.id, {
        id: c.id,
        onchainCandidateId: i + 1,
        fullName: c.fullName,
        age: c.age,
        partyName: c.partyName,
        partySlogan: c.partySlogan,
        address: c.address,
        manifesto: c.manifesto,
        qualifications: c.qualifications,
        walletAddress: c.wallet,
        approvalStatus: "approved",
        approvedBy: admin.id,
        approvedAt: now,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      });
    }

    // 5. Primary Active Election with Real 2-of-3 X25519 + Shamir Threshold Keys
    const electionId = "30000000-0000-0000-0000-000000000001";
    const ceremony = generateElectionThresholdKeys();
    const startMs = Date.now() - 3600_000;
    const endMs = Date.now() + 48 * 3600_000;

    this.elections.set(electionId, {
      id: electionId,
      onchainElectionId: 1,
      title: "National Civic Assembly General Election 2026",
      subtitle: "Constituency NA-01 — Cryptographically Sealed Ballot",
      description:
        "Official privacy-preserving blockchain election powered by Ethereum Sepolia UUPS smart contracts, single-use EVT ballot authorization tokens, and 2-of-3 independent Trustee threshold decryption.",
      constituency: "NA-01 Federal Capital",
      rules:
        "1. One verified citizen, one single-use EVT token per round.\n2. Maximum 8 approved candidates per round.\n3. Ballots are ECIES-encrypted to the threshold public key; zero plaintext choices are ever logged or visible to Admin/Trustees.\n4. Tally unlocks strictly after voting closes, turnout meets minimum threshold (3+), and 2 of 3 Trustees sign.\n5. Ties advance to runoff; deadlock after maximum runoff rounds triggers DECLARE_VOID.",
      status: "active",
      currentRound: 1,
      maxRunoffRounds: 2,
      maxCandidates: 8,
      minEligibleVoters: 3,
      minSubmittedBallots: 3,
      startTime: new Date(startMs).toISOString(),
      endTime: new Date(endMs).toISOString(),
      electionPublicKeyHex: ceremony.electionPublicKeyDerHex,
      chainId: env.sepoliaChainId,
      contractAddress: env.legacyEvotingProxyAddress,
      createdBy: admin.id,
      createdAt: now,
      updatedAt: now,
    });

    // Distribute 3 Shamir shares to the 3 independent Trustees
    const trusteeList = Array.from(this.trustees.values()).sort(
      (a, b) => a.trusteeSlot - b.trusteeSlot
    );
    ceremony.trusteeShares.forEach((share, idx) => {
      const t = trusteeList[idx];
      this.trusteeElectionShares.push({
        electionId,
        trusteeSlot: share.x,
        trusteeUserId: t.userId,
        shareX: share.x,
        shareYHex: share.yHex,
        commitmentHash: share.commitmentHash,
      });
    });

    // Attach 4 approved candidates to round 1
    candSpecs.forEach((c, idx) => {
      this.electionCandidates.push({
        id: `ec-1-${idx}`,
        electionId,
        candidateId: c.id,
        roundNumber: 1,
        ballotSlot: idx,
        isActiveInRound: true,
      });
    });

    // Grant eligibility to the 3 approved demo voters
    for (const vp of this.voterProfiles.values()) {
      if (vp.verificationStatus === "approved") {
        this.voterEligibility.push({
          id: `elig-${vp.id}`,
          electionId,
          voterProfileId: vp.id,
          userId: vp.userId,
          isEligible: true,
          evtMinted: true,
          createdAt: now,
        });
      }
    }

    // Upcoming election for rich mobile dashboard
    const upcomingId = "30000000-0000-0000-0000-000000000002";
    const upcomingCeremony = generateElectionThresholdKeys();
    this.elections.set(upcomingId, {
      id: upcomingId,
      onchainElectionId: 2,
      title: "Provincial Metropolitan Council Referendum",
      subtitle: "Urban Mobility & Clean Energy Mandate",
      description:
        "Scheduled referendum allowing verified metropolitan citizens to vote on municipal transit and solar energy funding priorities.",
      constituency: "Metropolitan Zone A",
      rules:
        "Standard VOTEX constitutional rules apply: 1 EVT per voter, 2-of-3 Trustee threshold tally release, minimum 3 eligible voters and 3 submitted ballots.",
      status: "scheduled",
      currentRound: 1,
      maxRunoffRounds: 2,
      maxCandidates: 8,
      minEligibleVoters: 3,
      minSubmittedBallots: 3,
      startTime: new Date(Date.now() + 72 * 3600_000).toISOString(),
      endTime: new Date(Date.now() + 120 * 3600_000).toISOString(),
      electionPublicKeyHex: upcomingCeremony.electionPublicKeyDerHex,
      chainId: env.sepoliaChainId,
      contractAddress: env.legacyEvotingProxyAddress,
      createdBy: admin.id,
      createdAt: now,
      updatedAt: now,
    });
    upcomingCeremony.trusteeShares.forEach((share, idx) => {
      const t = trusteeList[idx];
      this.trusteeElectionShares.push({
        electionId: upcomingId,
        trusteeSlot: share.x,
        trusteeUserId: t.userId,
        shareX: share.x,
        shareYHex: share.yHex,
        commitmentHash: share.commitmentHash,
      });
    });
    candSpecs.slice(0, 2).forEach((c, idx) => {
      this.electionCandidates.push({
        id: `ec-2-${idx}`,
        electionId: upcomingId,
        candidateId: c.id,
        roundNumber: 1,
        ballotSlot: idx,
        isActiveInRound: true,
      });
    });

    // Welcome notifications
    this.pushNotification(
      "10000000-0000-0000-0000-000000000101",
      "election_announcement",
      "General Election 2026 is Now Open",
      "Your voter registration is verified and 1 EVT voting right is ready for NA-01.",
      { electionId }
    );
    this.pushNotification(
      "10000000-0000-0000-0000-000000000011",
      "trustee_action",
      "Threshold Key Share Assigned",
      "Your Shamir key share (Slot #1 of 3) is active for General Election 2026.",
      { electionId }
    );

    this.appendAuditLog({
      actorUserId: admin.id,
      actorRole: "admin",
      action: "SYSTEM_INITIALIZED",
      entityType: "system",
      entityId: "votex-genesis",
      payload: { persistenceMode: this.persistenceMode, trusteesCount: 3 },
    });
  }

  public pushNotification(
    userId: string,
    category: NotificationCategory,
    title: string,
    body: string,
    metadata: Record<string, unknown> = {}
  ): NotificationItem {
    const item: NotificationItem = {
      id: uuidv4(),
      userId,
      category,
      title,
      body,
      metadata,
      isRead: false,
      createdAt: new Date().toISOString(),
    };
    this.notifications.unshift(item);
    return item;
  }

  public appendAuditLog(params: {
    actorUserId?: string;
    actorRole: string;
    action: string;
    entityType: string;
    entityId?: string;
    payload?: Record<string, unknown>;
  }): AuditLogEntry {
    const prevHash =
      this.auditLogs.length > 0
        ? this.auditLogs[0].entryHash
        : "0000000000000000000000000000000000000000000000000000000000000000";
    const id = this.auditLogs.length + 1;
    const createdAt = new Date().toISOString();
    const safePayload = params.payload || {};
    const entryHash = computeAuditHash(prevHash, {
      id,
      actorUserId: params.actorUserId || null,
      actorRole: params.actorRole,
      action: params.action,
      entityType: params.entityType,
      entityId: params.entityId || null,
      payload: safePayload,
      createdAt,
    });
    const entry: AuditLogEntry = {
      id,
      actorUserId: params.actorUserId,
      actorRole: params.actorRole,
      action: params.action,
      entityType: params.entityType,
      entityId: params.entityId,
      payload: safePayload,
      prevHash,
      entryHash,
      createdAt,
    };
    this.auditLogs.unshift(entry);
    return entry;
  }

  public findUserByEmail(email: string): User | undefined {
    const lower = email.trim().toLowerCase();
    for (const u of this.users.values()) {
      if (u.email.toLowerCase() === lower) return u;
    }
    return undefined;
  }

  public findVoterProfileByUserId(userId: string): VoterProfile | undefined {
    for (const vp of this.voterProfiles.values()) {
      if (vp.userId === userId) return vp;
    }
    return undefined;
  }

  public findVoterProfileByCnicBlindIndex(blindIndex: string): VoterProfile | undefined {
    for (const vp of this.voterProfiles.values()) {
      if (vp.cnicBlindIndex === blindIndex) return vp;
    }
    return undefined;
  }

  public findTrusteeByUserId(userId: string): TrusteeAccount | undefined {
    for (const t of this.trustees.values()) {
      if (t.userId === userId) return t;
    }
    return undefined;
  }
}

export const store = new VotexDataStore();
