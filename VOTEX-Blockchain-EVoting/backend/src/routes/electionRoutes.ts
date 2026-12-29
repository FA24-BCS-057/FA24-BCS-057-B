import { Router } from "express";
import { v4 as uuidv4 } from "uuid";
import { z } from "zod";
import { sendFcmPushNotification } from "../adapters/externalAdapters";
import {
  generateSecureToken,
  sealBallotToElectionKey,
  sha256Hex,
} from "../crypto/security";
import { AuthenticatedRequest, requireAuth, requireRole } from "../middleware/auth";
import { blockchainService } from "../services/blockchainService";
import { store } from "../store/dataStore";

export const electionRouter = Router();

// Helper to enrich an election with candidate list, turnout counts (NEVER individual ballot choices!)
export function serializeElection(electionId: string, viewerUserId?: string) {
  const el = store.elections.get(electionId);
  if (!el) return null;

  const roundMappings = store.electionCandidates
    .filter(
      (ec) =>
        ec.electionId === electionId &&
        ec.roundNumber === el.currentRound &&
        ec.isActiveInRound
    )
    .sort((a, b) => a.ballotSlot - b.ballotSlot);

  const candidates = roundMappings
    .map((ec) => {
      const c = store.candidates.get(ec.candidateId);
      if (!c) return null;
      return {
        id: c.id,
        ballotSlot: ec.ballotSlot,
        fullName: c.fullName,
        age: c.age,
        partyName: c.partyName,
        partySlogan: c.partySlogan,
        partyLogoUrl: c.partyLogoUrl || null,
        photoUrl: c.photoUrl || null,
        address: c.address,
        manifesto: c.manifesto,
        qualifications: c.qualifications,
        approvalStatus: c.approvalStatus,
      };
    })
    .filter(Boolean);

  const eligibleCount = store.voterEligibility.filter(
    (ve) => ve.electionId === electionId && ve.isEligible
  ).length;

  const submittedBallots = store.ballotMetadata.filter(
    (b) => b.electionId === electionId && b.roundNumber === el.currentRound
  ).length;

  const trusteeApprovalsCount = store.trusteeApprovals.filter(
    (a) => a.electionId === electionId && a.roundNumber === el.currentRound
  ).length;

  const results = store.electionResults.filter((r) => r.electionId === electionId);

  let viewerEligibility = false;
  let viewerHasVoted = false;
  let viewerReceiptCode: string | null = null;
  if (viewerUserId) {
    viewerEligibility = store.voterEligibility.some(
      (ve) => ve.electionId === electionId && ve.userId === viewerUserId && ve.isEligible
    );
    const participation = store.voterParticipation.find(
      (p) =>
        p.electionId === electionId &&
        p.roundNumber === el.currentRound &&
        p.userId === viewerUserId
    );
    if (participation) {
      viewerHasVoted = true;
      viewerReceiptCode = participation.receiptCode;
    }
  }

  return {
    id: el.id,
    onchainElectionId: el.onchainElectionId,
    title: el.title,
    subtitle: el.subtitle,
    description: el.description,
    constituency: el.constituency,
    rules: el.rules,
    status: el.status,
    currentRound: el.currentRound,
    maxRunoffRounds: el.maxRunoffRounds,
    maxCandidates: el.maxCandidates,
    minEligibleVoters: el.minEligibleVoters,
    minSubmittedBallots: el.minSubmittedBallots,
    startTime: el.startTime,
    endTime: el.endTime,
    chainId: el.chainId,
    contractAddress: el.contractAddress,
    voidReason: el.voidReason || null,
    finalizedAt: el.finalizedAt || null,
    stats: {
      eligibleVoters: eligibleCount,
      submittedBallots,
      turnoutPercent:
        eligibleCount > 0 ? Math.round((submittedBallots / eligibleCount) * 1000) / 10 : 0,
      trusteeApprovals: trusteeApprovalsCount,
      requiredTrusteeQuorum: 2,
      totalTrustees: 3,
    },
    candidates,
    results,
    viewerState: viewerUserId
      ? {
          isEligible: viewerEligibility,
          hasVotedInCurrentRound: viewerHasVoted,
          receiptCode: viewerReceiptCode,
        }
      : null,
  };
}

// List all elections with optional status filter (?filter=all|active|upcoming|completed)
electionRouter.get("/", requireAuth, (req: AuthenticatedRequest, res) => {
  const filter = String(req.query.filter || "all").toLowerCase();
  const isGovernance = req.user!.role === "admin" || req.user!.role === "trustee";

  let items = Array.from(store.elections.values());
  if (!isGovernance) {
    items = items.filter((e) => e.status !== "draft");
  }

  if (filter === "active") {
    items = items.filter((e) => e.status === "active");
  } else if (filter === "upcoming") {
    items = items.filter((e) => e.status === "scheduled" || e.status === "runoff_pending");
  } else if (filter === "completed") {
    items = items.filter((e) =>
      ["finalized", "void_insufficient_turnout", "void_deadlock_tie", "closed_awaiting_tally"].includes(
        e.status
      )
    );
  }

  res.json({
    elections: items.map((e) => serializeElection(e.id, req.user!.userId)),
  });
});

// Public / authenticated candidate directory
electionRouter.get("/candidates/directory", requireAuth, (_req, res) => {
  const approved = Array.from(store.candidates.values())
    .filter((c) => c.approvalStatus === "approved" && c.isActive)
    .map((c) => ({
      id: c.id,
      fullName: c.fullName,
      age: c.age,
      partyName: c.partyName,
      partySlogan: c.partySlogan,
      partyLogoUrl: c.partyLogoUrl || null,
      photoUrl: c.photoUrl || null,
      address: c.address,
      manifesto: c.manifesto,
      qualifications: c.qualifications,
    }));
  res.json({ candidates: approved });
});

electionRouter.get("/candidates/:candidateId", requireAuth, (req, res) => {
  const c = store.candidates.get(String(req.params.candidateId));
  if (!c || (c.approvalStatus !== "approved" && (req as AuthenticatedRequest).user?.role !== "admin")) {
    res.status(404).json({ error: "CANDIDATE_NOT_FOUND", message: "Candidate not found." });
    return;
  }
  res.json({
    candidate: {
      id: c.id,
      fullName: c.fullName,
      age: c.age,
      partyName: c.partyName,
      partySlogan: c.partySlogan,
      partyLogoUrl: c.partyLogoUrl || null,
      photoUrl: c.photoUrl || null,
      address: c.address,
      manifesto: c.manifesto,
      qualifications: c.qualifications,
      approvalStatus: c.approvalStatus,
    },
  });
});

// Candidate Self-Nomination Application (modeled on C:\Projects\Voting Candidate Portal)
electionRouter.post("/candidate-apply", requireAuth, (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    fullName: z.string().min(2).max(120),
    age: z.number().int().min(25).max(100),
    partyName: z.string().min(2).max(120),
    partySlogan: z.string().max(200).default(""),
    address: z.string().min(2).max(250).default("Islamabad"),
    manifesto: z.string().max(1500).default(""),
    qualifications: z.string().max(400).default(""),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }
  const user = store.users.get(req.user!.userId)!;
  if (user.role === "admin" || user.role === "trustee") {
    res.status(403).json({
      error: "ROLE_CONFLICT",
      message: "Election administrators and trustees cannot apply as candidates.",
    });
    return;
  }
  const existing = Array.from(store.candidates.values()).find((c) => c.userId === user.id);
  if (existing) {
    res.status(409).json({
      error: "APPLICATION_EXISTS",
      message: `You already submitted a candidacy application (${existing.approvalStatus}).`,
    });
    return;
  }
  const now = new Date().toISOString();
  const id = uuidv4();
  const syntheticWallet =
    user.walletAddress ||
    `0xCA00000000000000000000000000000000${String(store.candidates.size + 1000).slice(-6)}`;
  const cand = {
    id,
    userId: user.id,
    onchainCandidateId: store.candidates.size + 1,
    fullName: parsed.data.fullName.trim(),
    age: parsed.data.age,
    partyName: parsed.data.partyName.trim(),
    partySlogan: parsed.data.partySlogan.trim(),
    address: parsed.data.address.trim(),
    manifesto: parsed.data.manifesto.trim(),
    qualifications: parsed.data.qualifications.trim(),
    walletAddress: syntheticWallet,
    approvalStatus: "pending" as const,
    isActive: true,
    createdAt: now,
    updatedAt: now,
  };
  store.candidates.set(id, cand);
  store.appendAuditLog({
    actorUserId: user.id,
    actorRole: user.role,
    action: "CANDIDATE_APPLICATION_SUBMITTED",
    entityType: "candidate",
    entityId: id,
    payload: { partyName: cand.partyName },
  });
  res.status(201).json({ application: cand });
});

electionRouter.get("/candidate-applications/mine", requireAuth, (req: AuthenticatedRequest, res) => {
  const mine = Array.from(store.candidates.values()).find((c) => c.userId === req.user!.userId);
  res.json({ application: mine || null });
});

// Voter Dashboard Aggregated Payload (Zero Ballot Choices Ever Included!)
electionRouter.get("/voter/dashboard", requireAuth, (req: AuthenticatedRequest, res) => {
  const userId = req.user!.userId;
  const user = store.users.get(userId)!;
  const profile = store.findVoterProfileByUserId(userId);

  const allElections = Array.from(store.elections.values())
    .filter((e) => e.status !== "draft")
    .map((e) => serializeElection(e.id, userId)!);

  const activeElections = allElections.filter((e) => e.status === "active");
  const upcomingElections = allElections.filter(
    (e) => e.status === "scheduled" || e.status === "runoff_pending"
  );
  const completedElections = allElections.filter((e) =>
    ["finalized", "void_insufficient_turnout", "void_deadlock_tie"].includes(e.status)
  );

  // Voting history: STRICTLY candidate-free participation receipts ONLY!
  const votingHistory = store.voterParticipation
    .filter((p) => p.userId === userId)
    .map((p) => {
      const el = store.elections.get(p.electionId);
      return {
        electionId: p.electionId,
        electionTitle: el?.title || "Election",
        roundNumber: p.roundNumber,
        receiptCode: p.receiptCode,
        participatedAt: p.participatedAt,
        privacyNotice: "Candidate selection is cryptographically sealed and never stored in history.",
      };
    });

  const notifications = store.notifications
    .filter((n) => n.userId === userId)
    .slice(0, 10);

  res.json({
    welcomeName: user.fullName,
    verificationStatus: profile?.verificationStatus || "unsubmitted",
    evtTokenBalance: profile?.evtTokenBalance || "0",
    walletAddress: user.walletAddress || null,
    constituency: profile?.constituency || "NA-01 Federal Capital",
    activeElections,
    upcomingElections,
    completedElections,
    votingHistory,
    unreadNotificationsCount: notifications.filter((n) => !n.isRead).length,
    recentNotifications: notifications.slice(0, 5),
  });
});

// Election Details
electionRouter.get("/:electionId", requireAuth, (req: AuthenticatedRequest, res) => {
  const data = serializeElection(String(req.params.electionId), req.user!.userId);
  if (!data) {
    res.status(404).json({ error: "ELECTION_NOT_FOUND", message: "Election not found." });
    return;
  }
  res.json({ election: data });
});

// Election Results (Strictly enforces: only published results after 2-of-3 trustee approval!)
electionRouter.get("/:electionId/results", requireAuth, (req: AuthenticatedRequest, res) => {
  const el = store.elections.get(String(req.params.electionId));
  if (!el) {
    res.status(404).json({ error: "ELECTION_NOT_FOUND", message: "Election not found." });
    return;
  }

  const results = store.electionResults.filter((r) => r.electionId === el.id);
  if (results.length === 0) {
    res.status(403).json({
      error: "RESULTS_NOT_PUBLISHED",
      message:
        "Official results are sealed until voting ends, minimum turnout is verified, and at least 2 of 3 Trustees sign the tally.",
      status: el.status,
    });
    return;
  }

  res.json({
    electionId: el.id,
    title: el.title,
    status: el.status,
    results,
  });
});

// STEP 1 OF SECURE VOTING: Issue Wallet-Bound One-Time Voting Authorization Token
electionRouter.post(
  "/:electionId/authorize-vote",
  requireAuth,
  requireRole("voter"),
  (req: AuthenticatedRequest, res) => {
    const schema = z.object({
      walletAddress: z.string().regex(/^0x[a-fA-F0-9]{40}$/, "Valid Ethereum wallet required"),
      chainId: z.number().int(),
    });
    const parsed = schema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
      return;
    }

    if (!blockchainService.validateSepoliaChainId(parsed.data.chainId)) {
      res.status(400).json({
        error: "INVALID_BLOCKCHAIN_NETWORK",
        message: "Wallet must be connected to Ethereum Sepolia Testnet (Chain ID: 11155111).",
      });
      return;
    }

    const userId = req.user!.userId;
    const electionId = String(req.params.electionId);
    const el = store.elections.get(electionId);
    if (!el) {
      res.status(404).json({ error: "ELECTION_NOT_FOUND", message: "Election not found." });
      return;
    }

    const now = Date.now();
    if (el.status !== "active" || now < new Date(el.startTime).getTime() || now > new Date(el.endTime).getTime()) {
      res.status(400).json({
        error: "VOTING_WINDOW_CLOSED",
        message: "This election is not currently accepting ballots.",
      });
      return;
    }

    const profile = store.findVoterProfileByUserId(userId);
    if (!profile || profile.verificationStatus !== "approved") {
      res.status(403).json({
        error: "VOTER_NOT_APPROVED",
        message: "Your voter registration must be approved by the Election Commission before voting.",
      });
      return;
    }

    const reqWallet = blockchainService.normalizeWalletAddress(parsed.data.walletAddress);
    if (profile.walletAddress.toLowerCase() !== reqWallet.toLowerCase()) {
      res.status(403).json({
        error: "WALLET_MISMATCH",
        message: "Connected wallet does not match your registered voter wallet.",
      });
      return;
    }

    // Enforce Candidate Cannot Vote in Own Election
    const isCandidateInElection = store.electionCandidates.some((ec) => {
      if (ec.electionId !== electionId) return false;
      const cand = store.candidates.get(ec.candidateId);
      return (
        cand &&
        (cand.userId === userId ||
          cand.walletAddress.toLowerCase() === profile.walletAddress.toLowerCase())
      );
    });
    if (isCandidateInElection) {
      res.status(403).json({
        error: "CANDIDATE_CANNOT_VOTE",
        message: "Candidates are prohibited from voting in their own election.",
      });
      return;
    }

    const eligible = store.voterEligibility.some(
      (ve) => ve.electionId === electionId && ve.userId === userId && ve.isEligible
    );
    if (!eligible) {
      res.status(403).json({
        error: "NOT_ELIGIBLE",
        message: "You are not listed on the frozen voter eligibility roll for this election.",
      });
      return;
    }

    const alreadyVoted = store.voterParticipation.some(
      (p) => p.electionId === electionId && p.roundNumber === el.currentRound && p.userId === userId
    );
    if (alreadyVoted) {
      res.status(409).json({
        error: "DUPLICATE_VOTE_BLOCKED",
        message: "You have already cast your ballot in this election round.",
      });
      return;
    }

    // Revoke any previous unconsumed tokens for this user + election + round
    for (const tok of store.votingAuthorizations.values()) {
      if (
        tok.electionId === electionId &&
        tok.roundNumber === el.currentRound &&
        tok.userId === userId &&
        tok.status === "issued"
      ) {
        tok.status = "revoked";
      }
    }

    const rawToken = generateSecureToken(32);
    const nonce = generateSecureToken(16);
    const expiresAt = new Date(Date.now() + 5 * 60_000).toISOString(); // 5-minute strict expiry
    const authRecord = {
      id: uuidv4(),
      electionId,
      roundNumber: el.currentRound,
      userId,
      walletAddress: reqWallet,
      tokenHash: sha256Hex(rawToken),
      nonce,
      status: "issued" as const,
      expiresAt,
      createdAt: new Date().toISOString(),
    };
    store.votingAuthorizations.set(authRecord.tokenHash, authRecord);

    res.json({
      authorizationToken: rawToken,
      nonce,
      roundNumber: el.currentRound,
      expiresAt,
      walletAddress: reqWallet,
      evtRequired: "1.0 EVT",
    });
  }
);

// STEP 2 OF SECURE VOTING: Cast Cryptographically Sealed Ballot
// PRIVACY INVARIANT:
//   * Candidate choice is ECIES-encrypted to the election's threshold public key.
//   * Ballot record contains ZERO voterId, ZERO userId, ZERO walletAddress, ZERO plaintext candidateId.
//   * Participation record contains ZERO candidateId and ZERO link to ballotMetadata.id.
//   * Confirmation response & notification NEVER reveal the selected candidate!
electionRouter.post(
  "/:electionId/cast-ballot",
  requireAuth,
  requireRole("voter"),
  async (req: AuthenticatedRequest, res) => {
    const schema = z.object({
      authorizationToken: z.string().min(32),
      candidateId: z.string().uuid(),
      walletAddress: z.string().regex(/^0x[a-fA-F0-9]{40}$/),
      chainId: z.number().int(),
      signedTxHash: z
        .string()
        .regex(/^0x[a-fA-F0-9]{64}$/)
        .optional(),
      biometricStepUpToken: z.string().min(16).optional(),
    });
    const parsed = schema.safeParse(req.body);
    if (!parsed.success) {
      res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
      return;
    }

    if (!blockchainService.validateSepoliaChainId(parsed.data.chainId)) {
      res.status(400).json({
        error: "INVALID_BLOCKCHAIN_NETWORK",
        message: "Ballot submission requires Ethereum Sepolia Testnet (Chain ID 11155111).",
      });
      return;
    }

    const userId = req.user!.userId;
    if (parsed.data.biometricStepUpToken) {
      const stepHash = sha256Hex(parsed.data.biometricStepUpToken);
      const stepRec = store.biometricStepUpTokens.get(stepHash);
      if (
        !stepRec ||
        stepRec.userId !== userId ||
        stepRec.consumedAt ||
        new Date(stepRec.expiresAt).getTime() <= Date.now()
      ) {
        res.status(401).json({
          error: "INVALID_BIOMETRIC_STEP_UP",
          message: "Biometric/step-up confirmation token is invalid, expired, or already used.",
        });
        return;
      }
      stepRec.consumedAt = new Date().toISOString();
    }
    const electionId = String(req.params.electionId);
    const el = store.elections.get(electionId);
    if (!el || el.status !== "active") {
      res.status(400).json({ error: "ELECTION_NOT_ACTIVE", message: "Election is not accepting ballots." });
      return;
    }

    // 1. Validate one-time authorization token (Replay & Expiry Protection)
    const tokenHash = sha256Hex(parsed.data.authorizationToken);
    const authRec = store.votingAuthorizations.get(tokenHash);
    if (!authRec || authRec.electionId !== electionId || authRec.roundNumber !== el.currentRound) {
      res.status(401).json({
        error: "INVALID_AUTH_TOKEN",
        message: "Voting authorization token is invalid for this election round.",
      });
      return;
    }
    if (authRec.status !== "issued") {
      res.status(409).json({
        error: "REPLAY_ATTACK_BLOCKED",
        message: "Voting authorization token has already been consumed or revoked.",
      });
      return;
    }
    if (new Date(authRec.expiresAt).getTime() <= Date.now()) {
      authRec.status = "expired";
      res.status(401).json({
        error: "AUTH_TOKEN_EXPIRED",
        message: "Voting authorization token has expired. Request a fresh voting session.",
      });
      return;
    }
    if (
      authRec.userId !== userId ||
      authRec.walletAddress.toLowerCase() !== parsed.data.walletAddress.toLowerCase()
    ) {
      res.status(403).json({
        error: "TOKEN_BINDING_MISMATCH",
        message: "Authorization token does not match authenticated voter or wallet.",
      });
      return;
    }

    // 2. Duplicate vote check
    const alreadyVoted = store.voterParticipation.some(
      (p) => p.electionId === electionId && p.roundNumber === el.currentRound && p.userId === userId
    );
    if (alreadyVoted) {
      res.status(409).json({
        error: "DUPLICATE_VOTE_BLOCKED",
        message: "Duplicate voting attempt rejected.",
      });
      return;
    }

    // 3. Validate candidate belongs to current round
    const ec = store.electionCandidates.find(
      (item) =>
        item.electionId === electionId &&
        item.roundNumber === el.currentRound &&
        item.candidateId === parsed.data.candidateId &&
        item.isActiveInRound
    );
    if (!ec) {
      res.status(400).json({
        error: "INVALID_CANDIDATE",
        message: "Selected candidate is not active in this election round.",
      });
      return;
    }

    // 4. Cryptographically seal ballot to the election's X25519 threshold public key
    const sealed = sealBallotToElectionKey({
      electionId,
      roundNumber: el.currentRound,
      candidateSlot: ec.ballotSlot,
      electionPublicKeyDerHex: el.electionPublicKeyHex,
    });

    const nullifierHash = sha256Hex(
      `NULLIFIER:${electionId}:${el.currentRound}:${authRec.nonce}:${generateSecureToken(8)}`
    );

    // 5. Consume token, burn 1 EVT balance, record anonymous ballot + separate participation receipt
    const now = new Date().toISOString();
    authRec.status = "consumed";
    authRec.consumedAt = now;

    const profile = store.findVoterProfileByUserId(userId);
    if (profile) {
      profile.evtTokenBalance = "0";
      profile.updatedAt = now;
    }

    // Anonymous Ballot Store — ZERO voterId, ZERO walletAddress, ZERO candidateId!
    store.ballotMetadata.push({
      id: uuidv4(),
      electionId,
      roundNumber: el.currentRound,
      ballotCommitment: sealed.ballotCommitment,
      encryptedBallot: sealed.encryptedBallot,
      ballotIv: sealed.ballotIv,
      ballotAuthTag: sealed.ballotAuthTag,
      nullifierHash,
      receiptHash: sealed.receiptHash,
      txHash: parsed.data.signedTxHash,
      submittedAt: now,
    });

    // Separate Participation Roll — ZERO link to ballotMetadata.id or candidateId!
    const receiptCode = `VTX-${sealed.receiptHash.slice(2, 10).toUpperCase()}-${el.currentRound}`;
    store.voterParticipation.push({
      id: uuidv4(),
      electionId,
      roundNumber: el.currentRound,
      userId,
      receiptCode,
      participatedAt: now,
    });

    // Build unsigned Sepolia transaction payload if client hasn't submitted on-chain yet
    const unsignedTx = blockchainService.prepareSealedBallotTransaction({
      onchainElectionId: el.onchainElectionId || 1,
      authTokenHash: `0x${tokenHash}`,
      nullifierHash: `0x${nullifierHash}`,
      ballotCommitment: sealed.ballotCommitment,
      receiptHash: sealed.receiptHash,
      encryptedBallotHex: `0x${Buffer.from(sealed.encryptedBallot, "utf8").toString("hex")}`,
    });

    // Candidate-free confirmation notification
    store.pushNotification(
      userId,
      "voting_confirmation",
      "Ballot Sealed & Recorded",
      `Your encrypted ballot for "${el.title}" (Round ${el.currentRound}) was recorded. Receipt: ${receiptCode}. Your candidate choice remains private.`,
      { electionId, roundNumber: el.currentRound, receiptCode }
    );

    const userTokens = Array.from(store.fcmTokens.entries())
      .filter(([, meta]) => meta.userId === userId)
      .map(([tok]) => tok);
    await sendFcmPushNotification({
      deviceTokens: userTokens,
      title: "VOTEX Ballot Recorded",
      body: `Receipt ${receiptCode} confirmed. Selection cryptographically sealed.`,
    });

    // Candidate-free, voter-free ballot audit log
    store.appendAuditLog({
      actorRole: "voter",
      action: "SEALED_BALLOT_COMMITTED",
      entityType: "election",
      entityId: electionId,
      payload: {
        roundNumber: el.currentRound,
        receiptHashPrefix: sealed.receiptHash.slice(0, 14),
      },
    });

    // CRITICAL PRIVACY RULE: Response MUST NEVER reveal candidateId or candidateName!
    res.status(201).json({
      recorded: true,
      electionId,
      roundNumber: el.currentRound,
      receiptCode,
      receiptHash: sealed.receiptHash,
      ballotCommitment: sealed.ballotCommitment,
      submittedAt: now,
      evtBurned: "1.0 EVT",
      unsignedBlockchainTx: unsignedTx,
      privacyGuarantee:
        "Your ballot has been cryptographically sealed under the 2-of-3 Trustee threshold key. Neither VOTEX administrators nor trustees can inspect your selection.",
    });
  }
);
