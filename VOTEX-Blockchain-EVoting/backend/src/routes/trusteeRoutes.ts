import { Router } from "express";
import { v4 as uuidv4 } from "uuid";
import { z } from "zod";
import {
  computeTallyRootHash,
  decryptSealedBallotWithReconstructedKey,
  reconstructSecret2of3,
  sha256Hex,
} from "../crypto/security";
import { AuthenticatedRequest, requireAuth, requireRole } from "../middleware/auth";
import { CandidateTallyItem } from "../models/types";
import { store } from "../store/dataStore";
import { serializeElection } from "./electionRoutes";

export const trusteeRouter = Router();
trusteeRouter.use(requireAuth, requireRole("trustee"));

// 1. Trustee Dashboard
trusteeRouter.get("/dashboard", (req: AuthenticatedRequest, res) => {
  const userId = req.user!.userId;
  const trustee = store.findTrusteeByUserId(userId);
  if (!trustee) {
    res.status(403).json({ error: "TRUSTEE_NOT_FOUND", message: "No active trustee slot bound to this account." });
    return;
  }

  const assignedShares = store.trusteeElectionShares.filter(
    (s) => s.trusteeUserId === userId
  );

  const assignedElections = assignedShares
    .map((share) => {
      const el = serializeElection(share.electionId);
      if (!el) return null;
      const myApproval = store.trusteeApprovals.find(
        (a) =>
          a.electionId === share.electionId &&
          a.roundNumber === el.currentRound &&
          a.trusteeAccountId === trustee.id
      );
      const approvalsInRound = store.trusteeApprovals.filter(
        (a) => a.electionId === share.electionId && a.roundNumber === el.currentRound
      );
      return {
        ...el,
        myTrusteeSlot: share.trusteeSlot,
        myShareCommitment: share.commitmentHash,
        myApprovalSubmitted: Boolean(myApproval),
        myApprovalTimestamp: myApproval?.approvedAt || null,
        quorumProgress: `${approvalsInRound.length}/2 (of 3 Trustees)`,
        canApproveNow:
          el.status === "closed_awaiting_tally" &&
          !myApproval &&
          el.stats.submittedBallots >= el.minSubmittedBallots,
        insufficientTurnoutVoidable:
          el.status === "closed_awaiting_tally" &&
          el.stats.submittedBallots < el.minSubmittedBallots,
      };
    })
    .filter(Boolean);

  const myHistory = store.trusteeApprovals
    .filter((a) => a.trusteeAccountId === trustee.id)
    .map((a) => ({
      id: a.id,
      electionId: a.electionId,
      electionTitle: store.elections.get(a.electionId)?.title || "Election",
      roundNumber: a.roundNumber,
      trusteeSlot: a.trusteeSlot,
      decryptionShareProof: a.decryptionShareProof,
      approvedAt: a.approvedAt,
    }));

  res.json({
    trustee: {
      id: trustee.id,
      trusteeSlot: trustee.trusteeSlot,
      walletAddress: trustee.walletAddress,
      publicKeyHex: trustee.publicKeyHex,
      thresholdPolicy: "2-of-3 Cryptographic Shamir Threshold",
    },
    pendingActions: assignedElections.filter(
      (e: any) => e.canApproveNow || e.insufficientTurnoutVoidable
    ),
    assignedElections,
    completedActions: myHistory,
  });
});

// 2. Submit Cryptographic 2-of-3 Trustee Tally Approval & Decryption Share
//    - Blocks Admin/Voters via RBAC
//    - Blocks early release while voting is still open
//    - Blocks decryption if submittedBallots < minSubmittedBallots (Anonymity Gate!)
//    - 1st Trustee approval records share & proof ONLY (NEVER publishes results alone!)
//    - 2nd distinct Trustee approval reconstructs X25519 key in transient RAM,
//      decrypts anonymous shuffled ballots, verifies commitments, wipes key,
//      detects Winner vs Tie -> Runoff vs DECLARE_VOID!
trusteeRouter.post("/elections/:electionId/approve-tally", (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    signatureHex: z.string().min(16),
    attestationNote: z.string().max(300).optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const userId = req.user!.userId;
  const trustee = store.findTrusteeByUserId(userId);
  if (!trustee) {
    res.status(403).json({ error: "TRUSTEE_NOT_FOUND", message: "Trustee slot not found." });
    return;
  }

  const electionId = String(req.params.electionId);
  const el = store.elections.get(electionId);
  if (!el) {
    res.status(404).json({ error: "ELECTION_NOT_FOUND", message: "Election not found." });
    return;
  }

  // Auto-close if voting window naturally expired
  if (el.status === "active" && Date.now() > new Date(el.endTime).getTime()) {
    el.status = "closed_awaiting_tally";
  }

  if (el.status !== "closed_awaiting_tally") {
    res.status(400).json({
      error: "EARLY_TALLY_BLOCKED",
      message:
        "Tally approvals are strictly blocked until the election voting window has closed.",
      currentStatus: el.status,
    });
    return;
  }

  const roundNumber = el.currentRound;
  const roundBallots = store.ballotMetadata.filter(
    (b) => b.electionId === electionId && b.roundNumber === roundNumber
  );

  // STRICT ACADEMIC TEST MODE ANONYMITY GATE: minSubmittedBallots
  if (roundBallots.length < el.minSubmittedBallots) {
    res.status(400).json({
      error: "INSUFFICIENT_TURNOUT_FOR_DECRYPTION",
      message: `Cannot decrypt tally: submitted ballots (${roundBallots.length}) are below the minimum anonymity threshold (${el.minSubmittedBallots}). Trigger VOID_INSUFFICIENT_TURNOUT instead.`,
    });
    return;
  }

  const existingApproval = store.trusteeApprovals.find(
    (a) =>
      a.electionId === electionId &&
      a.roundNumber === roundNumber &&
      a.trusteeAccountId === trustee.id
  );
  if (existingApproval) {
    res.status(409).json({
      error: "ALREADY_APPROVED",
      message: "You have already submitted your cryptographic approval for this round.",
    });
    return;
  }

  const share = store.trusteeElectionShares.find(
    (s) => s.electionId === electionId && s.trusteeUserId === userId
  );
  if (!share) {
    res.status(403).json({ error: "NO_KEY_SHARE", message: "No key share assigned for this election." });
    return;
  }

  const now = new Date().toISOString();
  const proof = sha256Hex(
    `VOTEX-SHARE-PROOF:${electionId}:${roundNumber}:${trustee.trusteeSlot}:${share.commitmentHash}:${parsed.data.signatureHex}`
  );

  store.trusteeApprovals.push({
    id: uuidv4(),
    electionId,
    roundNumber,
    trusteeAccountId: trustee.id,
    trusteeSlot: trustee.trusteeSlot,
    shareX: share.shareX,
    shareYHex: share.shareYHex,
    decryptionShareProof: proof,
    signatureHex: parsed.data.signatureHex,
    approvedAt: now,
  });

  store.appendAuditLog({
    actorUserId: userId,
    actorRole: "trustee",
    action: "TRUSTEE_TALLY_APPROVED",
    entityType: "election",
    entityId: electionId,
    payload: {
      roundNumber,
      trusteeSlot: trustee.trusteeSlot,
      decryptionShareProof: proof.slice(0, 16),
    },
  });

  const roundApprovals = store.trusteeApprovals.filter(
    (a) => a.electionId === electionId && a.roundNumber === roundNumber
  );

  // 1-of-3 is NEVER enough to decrypt or publish results!
  if (roundApprovals.length < 2) {
    res.status(202).json({
      quorumReached: false,
      approvalsCount: roundApprovals.length,
      requiredQuorum: 2,
      message:
        "Cryptographic approval recorded (1/2). A second independent Trustee must approve before ballots can be decrypted and tallied.",
      decryptionShareProof: proof,
    });
    return;
  }

  // 2-OF-3 QUORUM REACHED! Reconstruct X25519 private key in transient RAM & compute aggregate tally
  const shareA = {
    x: roundApprovals[0].shareX,
    yHex: roundApprovals[0].shareYHex,
    commitmentHash: "",
  };
  const shareB = {
    x: roundApprovals[1].shareX,
    yHex: roundApprovals[1].shareYHex,
    commitmentHash: "",
  };
  const reconstructedKey = reconstructSecret2of3(shareA, shareB);

  const activeCandidates = store.electionCandidates
    .filter(
      (ec) =>
        ec.electionId === electionId &&
        ec.roundNumber === roundNumber &&
        ec.isActiveInRound
    )
    .sort((a, b) => a.ballotSlot - b.ballotSlot);

  const counts = new Array<number>(8).fill(0);
  try {
    // Decrypt anonymous ballots (which hold ZERO voter identity) in randomized order
    const shuffled = [...roundBallots].sort(() => Math.random() - 0.5);
    for (const ballot of shuffled) {
      const { slot } = decryptSealedBallotWithReconstructedKey({
        electionId,
        roundNumber,
        encryptedBallot: ballot.encryptedBallot,
        ballotIv: ballot.ballotIv,
        ballotAuthTag: ballot.ballotAuthTag,
        ballotCommitment: ballot.ballotCommitment,
        reconstructedPrivateKeyDer: reconstructedKey,
      });
      if (slot >= 0 && slot < 8) {
        counts[slot] += 1;
      }
    }
  } finally {
    // Immediately zero-fill reconstructed key from memory
    reconstructedKey.fill(0);
  }

  const totalBallots = roundBallots.length;
  const totalEligible = store.voterEligibility.filter(
    (ve) => ve.electionId === electionId && ve.isEligible
  ).length;

  const tallies: CandidateTallyItem[] = activeCandidates.map((ec) => {
    const cand = store.candidates.get(ec.candidateId)!;
    const votes = counts[ec.ballotSlot] || 0;
    return {
      candidateId: cand.id,
      fullName: cand.fullName,
      partyName: cand.partyName,
      ballotSlot: ec.ballotSlot,
      votes,
      percentage: totalBallots > 0 ? Math.round((votes / totalBallots) * 1000) / 10 : 0,
    };
  });

  // Deterministic Winner / Tie / Runoff / DECLARE_VOID Evaluation
  let highestVotes = -1;
  for (const t of tallies) {
    if (t.votes > highestVotes) highestVotes = t.votes;
  }
  const topCandidates = tallies.filter((t) => t.votes === highestVotes && highestVotes > 0);
  const isTie = topCandidates.length !== 1;
  const completedRunoffs = roundNumber - 1;
  const declareVoidDeadlock = isTie && completedRunoffs >= el.maxRunoffRounds;

  const tallyRootHash = computeTallyRootHash(electionId, roundNumber, counts);

  const resultRecord = {
    id: uuidv4(),
    electionId,
    roundNumber,
    totalEligibleVoters: totalEligible,
    totalSubmittedBallots: totalBallots,
    candidateTallies: tallies,
    winnerCandidateId: !isTie ? topCandidates[0].candidateId : undefined,
    winnerName: !isTie ? topCandidates[0].fullName : undefined,
    isTie,
    tiedCandidateIds: isTie ? topCandidates.map((c) => c.candidateId) : [],
    declaredVoid: declareVoidDeadlock,
    voidCode: declareVoidDeadlock ? ("VOID_DEADLOCK_TIE" as const) : undefined,
    tallyRootHash,
    trusteeQuorumCount: roundApprovals.length,
    publishedAt: now,
  };
  store.electionResults.push(resultRecord);

  if (!isTie) {
    el.status = "finalized";
    el.finalizedAt = now;
  } else if (declareVoidDeadlock) {
    el.status = "void_deadlock_tie";
    el.voidReason = "DECLARE_VOID: Maximum runoff rounds ended in a tie.";
    el.finalizedAt = now;
  } else {
    el.status = "runoff_pending";
  }
  el.updatedAt = now;

  // Notify all eligible voters of certified outcome
  for (const ve of store.voterEligibility) {
    if (ve.electionId === electionId) {
      store.pushNotification(
        ve.userId,
        "results_published",
        declareVoidDeadlock
          ? "Election Declared Void (Deadlock Tie)"
          : isTie
          ? "Tie Detected — Runoff Round Required"
          : "Official Election Results Certified",
        declareVoidDeadlock
          ? `"${el.title}" reached maximum runoff rounds in a tie and was declared VOID per constitutional policy.`
          : isTie
          ? `Round ${roundNumber} of "${el.title}" ended in a tie. A runoff round will be scheduled.`
          : `2-of-3 Trustees certified "${el.title}". Winner: ${resultRecord.winnerName}.`,
        { electionId, roundNumber, tallyRootHash }
      );
    }
  }

  store.appendAuditLog({
    actorUserId: userId,
    actorRole: "trustee",
    action: declareVoidDeadlock
      ? "ELECTION_DECLARED_VOID_DEADLOCK"
      : isTie
      ? "ELECTION_TIE_RUNOFF_REQUIRED"
      : "ELECTION_TALLY_CERTIFIED",
    entityType: "election",
    entityId: electionId,
    payload: {
      roundNumber,
      tallyRootHash,
      trusteeQuorumCount: roundApprovals.length,
      isTie,
      declaredVoid: declareVoidDeadlock,
    },
  });

  res.json({
    quorumReached: true,
    approvalsCount: roundApprovals.length,
    electionStatus: el.status,
    result: resultRecord,
  });
});

// 3. Finalize Insufficient Turnout as Permanently Undecrypted VOID_INSUFFICIENT_TURNOUT
trusteeRouter.post("/elections/:electionId/void-insufficient-turnout", (req: AuthenticatedRequest, res) => {
  const electionId = String(req.params.electionId);
  const el = store.elections.get(electionId);
  if (!el) {
    res.status(404).json({ error: "ELECTION_NOT_FOUND", message: "Election not found." });
    return;
  }

  if (el.status === "active" && Date.now() > new Date(el.endTime).getTime()) {
    el.status = "closed_awaiting_tally";
  }
  if (el.status !== "closed_awaiting_tally") {
    res.status(400).json({ error: "INVALID_STATE", message: "Election must be closed awaiting tally." });
    return;
  }

  const submitted = store.ballotMetadata.filter(
    (b) => b.electionId === electionId && b.roundNumber === el.currentRound
  ).length;

  if (submitted >= el.minSubmittedBallots) {
    res.status(400).json({
      error: "TURNOUT_THRESHOLD_MET",
      message: "Turnout threshold was met; proceed with 2-of-3 Trustee tally decryption.",
    });
    return;
  }

  const now = new Date().toISOString();
  el.status = "void_insufficient_turnout";
  el.voidReason = `VOID_INSUFFICIENT_TURNOUT: Submitted ballots (${submitted}) below minimum anonymity floor (${el.minSubmittedBallots}). Ciphertexts remain permanently undecrypted.`;
  el.finalizedAt = now;
  el.updatedAt = now;

  const resultRecord = {
    id: uuidv4(),
    electionId,
    roundNumber: el.currentRound,
    totalEligibleVoters: store.voterEligibility.filter((v) => v.electionId === electionId && v.isEligible).length,
    totalSubmittedBallots: submitted,
    candidateTallies: [],
    isTie: false,
    tiedCandidateIds: [],
    declaredVoid: true,
    voidCode: "VOID_INSUFFICIENT_TURNOUT" as const,
    trusteeQuorumCount: 0,
    publishedAt: now,
  };
  store.electionResults.push(resultRecord);

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: "trustee",
    action: "ELECTION_VOID_INSUFFICIENT_TURNOUT",
    entityType: "election",
    entityId: electionId,
    payload: { submitted, minSubmittedBallots: el.minSubmittedBallots },
  });

  res.json({ electionStatus: el.status, result: resultRecord });
});
