import { Router } from "express";
import { v4 as uuidv4 } from "uuid";
import { z } from "zod";
import {
  generateElectionThresholdKeys,
  hashCnicBlindIndex,
  normalizeCnic,
} from "../crypto/security";
import { AuthenticatedRequest, requireAuth, requireRole } from "../middleware/auth";
import { blockchainService } from "../services/blockchainService";
import { ensureKycRecord } from "../services/kycService";
import { store } from "../store/dataStore";
import { serializeElection } from "./electionRoutes";

export const adminRouter = Router();
adminRouter.use(requireAuth, requireRole("admin"));

// 1. Admin Dashboard Live Statistics (Strictly from Database Records — Zero Individual Ballots)
adminRouter.get("/dashboard", (_req, res) => {
  const voterProfiles = Array.from(store.voterProfiles.values());
  const candidates = Array.from(store.candidates.values());
  const elections = Array.from(store.elections.values());

  res.json({
    metrics: {
      totalRegisteredVoters: voterProfiles.length,
      approvedVoters: voterProfiles.filter((v) => v.verificationStatus === "approved").length,
      pendingRegistrations: voterProfiles.filter((v) => v.verificationStatus === "pending").length,
      rejectedRegistrations: voterProfiles.filter((v) => v.verificationStatus === "rejected").length,
      totalCandidates: candidates.length,
      approvedCandidates: candidates.filter((c) => c.approvalStatus === "approved").length,
      pendingCandidates: candidates.filter((c) => c.approvalStatus === "pending").length,
      activeElections: elections.filter((e) => e.status === "active").length,
      upcomingElections: elections.filter(
        (e) => e.status === "scheduled" || e.status === "draft" || e.status === "runoff_pending"
      ).length,
      completedElections: elections.filter((e) =>
        ["finalized", "void_insufficient_turnout", "void_deadlock_tie"].includes(e.status)
      ).length,
      totalEligibleAssignments: store.voterEligibility.filter((ve) => ve.isEligible).length,
      totalSubmittedBallots: store.ballotMetadata.length,
      activeTrustees: Array.from(store.trustees.values()).filter((t) => t.isActive).length,
    },
    elections: elections.map((e) => serializeElection(e.id)),
    recentAuditLogs: store.auditLogs.slice(0, 15),
  });
});

// 2. Voter Management (Search, Filter, Approve, Reject, Suspend, Eligibility)
adminRouter.get("/voters", (req, res) => {
  const search = String(req.query.search || "").trim().toLowerCase();
  const status = String(req.query.status || "all").toLowerCase();

  let list = Array.from(store.voterProfiles.values()).map((vp) => {
    const user = store.users.get(vp.userId);
    const requests = Array.from(store.registrationRequests.values()).filter(
      (r) => r.voterProfileId === vp.id
    );
    return {
      profileId: vp.id,
      userId: vp.userId,
      fullName: user?.fullName || "Unknown",
      email: user?.email || "",
      phone: user?.phone || "",
      accountStatus: user?.status || "active",
      cnicMasked: vp.cnicMasked,
      age: vp.age,
      constituency: vp.constituency,
      walletAddress: vp.walletAddress,
      verificationStatus: vp.verificationStatus,
      nadraAdapter: vp.nadraAdapter,
      nadraReferenceId: vp.nadraReferenceId,
      evtTokenBalance: vp.evtTokenBalance,
      createdAt: vp.createdAt,
      history: requests,
    };
  });

  if (status !== "all") {
    list = list.filter((v) => v.verificationStatus === status);
  }
  if (search) {
    list = list.filter(
      (v) =>
        v.fullName.toLowerCase().includes(search) ||
        v.email.toLowerCase().includes(search) ||
        v.walletAddress.toLowerCase().includes(search) ||
        v.constituency.toLowerCase().includes(search)
    );
  }

  res.json({ voters: list });
});

adminRouter.post("/voters/:profileId/review", (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    decision: z.enum(["approve", "reject"]),
    reason: z.string().max(300).optional(),
    grantElectionIds: z.array(z.string().uuid()).optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const vp = store.voterProfiles.get(String(req.params.profileId));
  if (!vp) {
    res.status(404).json({ error: "VOTER_NOT_FOUND", message: "Voter profile not found." });
    return;
  }

  const now = new Date().toISOString();
  const isApprove = parsed.data.decision === "approve";
  vp.verificationStatus = isApprove ? "approved" : "rejected";
  vp.nadraVerifiedAt = isApprove ? now : undefined;
  vp.onchainVerified = isApprove;
  vp.evtTokenBalance = isApprove ? "1000000000000000000" : "0";
  vp.updatedAt = now;

  // Keep KYC state machine synchronized
  const kycRec = ensureKycRecord(vp.userId);
  kycRec.state = isApprove ? "APPROVED" : "REJECTED";
  kycRec.adminReviewedBy = req.user!.userId;
  kycRec.adminReviewedAt = now;
  kycRec.adminDecisionReason = isApprove
    ? parsed.data.reason || "Approved by Election Commission."
    : parsed.data.reason || "Verification criteria not met.";
  kycRec.updatedAt = now;

  // Update registration request history
  for (const r of store.registrationRequests.values()) {
    if (r.voterProfileId === vp.id && r.status === "pending") {
      r.status = vp.verificationStatus;
      r.reviewedBy = req.user!.userId;
      r.reviewedAt = now;
      r.rejectionReason = isApprove ? undefined : parsed.data.reason || "Verification criteria not met";
    }
  }

  // If approved, grant eligibility on specified elections or currently active/scheduled elections
  if (isApprove) {
    const targetElectionIds =
      parsed.data.grantElectionIds && parsed.data.grantElectionIds.length > 0
        ? parsed.data.grantElectionIds
        : Array.from(store.elections.values())
            .filter((e) => ["draft", "scheduled", "active"].includes(e.status))
            .map((e) => e.id);

    for (const eid of targetElectionIds) {
      const exists = store.voterEligibility.some(
        (ve) => ve.electionId === eid && ve.voterProfileId === vp.id
      );
      if (!exists) {
        store.voterEligibility.push({
          id: uuidv4(),
          electionId: eid,
          voterProfileId: vp.id,
          userId: vp.userId,
          isEligible: true,
          evtMinted: true,
          createdAt: now,
        });
      }
    }
  }

  store.pushNotification(
    vp.userId,
    "approval",
    isApprove ? "Voter Registration Approved" : "Voter Registration Rejected",
    isApprove
      ? "Congratulations! Your identity is verified and 1 EVT voting right has been issued."
      : `Your voter registration was rejected: ${parsed.data.reason || "Please review your details."}`,
    { profileId: vp.id, decision: parsed.data.decision }
  );

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: "admin",
    action: isApprove ? "VOTER_APPROVED" : "VOTER_REJECTED",
    entityType: "voter_profile",
    entityId: vp.id,
    payload: { cnicMasked: vp.cnicMasked, decision: parsed.data.decision },
  });

  res.json({ profile: vp });
});

adminRouter.post("/voters/:userId/suspend", (req: AuthenticatedRequest, res) => {
  const schema = z.object({ suspend: z.boolean() });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }
  const user = store.users.get(String(req.params.userId));
  if (!user || user.role !== "voter") {
    res.status(404).json({ error: "VOTER_NOT_FOUND", message: "Voter account not found." });
    return;
  }
  user.status = parsed.data.suspend ? "suspended" : "active";
  user.updatedAt = new Date().toISOString();

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: "admin",
    action: parsed.data.suspend ? "VOTER_SUSPENDED" : "VOTER_REINSTATED",
    entityType: "user",
    entityId: user.id,
  });

  res.json({ userId: user.id, status: user.status });
});

// 3. Candidate Management (Add, Edit, Approve/Reject)
adminRouter.get("/candidates", (_req, res) => {
  res.json({ candidates: Array.from(store.candidates.values()) });
});

adminRouter.post("/candidates", (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    fullName: z.string().min(2).max(120),
    age: z.number().int().min(25).max(100),
    partyName: z.string().min(2).max(120),
    partySlogan: z.string().max(200).default(""),
    partyLogoUrl: z.string().url().optional().or(z.literal("")),
    photoUrl: z.string().url().optional().or(z.literal("")),
    address: z.string().min(2).max(250),
    manifesto: z.string().max(1500).default(""),
    qualifications: z.string().max(400).default(""),
    walletAddress: z.string().regex(/^0x[a-fA-F0-9]{40}$/),
    cnic: z.string().optional(),
    autoApprove: z.boolean().default(true),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const wallet = blockchainService.normalizeWalletAddress(parsed.data.walletAddress);
  for (const existing of store.candidates.values()) {
    if (existing.walletAddress.toLowerCase() === wallet.toLowerCase()) {
      res.status(409).json({ error: "DUPLICATE_CANDIDATE_WALLET", message: "Candidate wallet already registered." });
      return;
    }
  }
  for (const t of store.trustees.values()) {
    if (t.walletAddress.toLowerCase() === wallet.toLowerCase()) {
      res.status(409).json({ error: "ROLE_CONFLICT", message: "Trustee wallet cannot be a candidate." });
      return;
    }
  }

  let cnicBlindIndex: string | undefined;
  if (parsed.data.cnic) {
    cnicBlindIndex = hashCnicBlindIndex(normalizeCnic(parsed.data.cnic));
  }

  const now = new Date().toISOString();
  const id = uuidv4();
  const candidate = {
    id,
    onchainCandidateId: store.candidates.size + 1,
    fullName: parsed.data.fullName.trim(),
    age: parsed.data.age,
    partyName: parsed.data.partyName.trim(),
    partySlogan: parsed.data.partySlogan.trim(),
    partyLogoUrl: parsed.data.partyLogoUrl || undefined,
    photoUrl: parsed.data.photoUrl || undefined,
    address: parsed.data.address.trim(),
    manifesto: parsed.data.manifesto.trim(),
    qualifications: parsed.data.qualifications.trim(),
    walletAddress: wallet,
    cnicBlindIndex,
    approvalStatus: parsed.data.autoApprove ? ("approved" as const) : ("pending" as const),
    approvedBy: parsed.data.autoApprove ? req.user!.userId : undefined,
    approvedAt: parsed.data.autoApprove ? now : undefined,
    isActive: true,
    createdAt: now,
    updatedAt: now,
  };
  store.candidates.set(id, candidate);

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: "admin",
    action: "CANDIDATE_CREATED",
    entityType: "candidate",
    entityId: id,
    payload: { partyName: candidate.partyName, approvalStatus: candidate.approvalStatus },
  });

  res.status(201).json({ candidate });
});

adminRouter.patch("/candidates/:candidateId/review", (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    decision: z.enum(["approve", "reject"]),
    reason: z.string().max(300).optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const cand = store.candidates.get(String(req.params.candidateId));
  if (!cand) {
    res.status(404).json({ error: "CANDIDATE_NOT_FOUND", message: "Candidate not found." });
    return;
  }

  const now = new Date().toISOString();
  cand.approvalStatus = parsed.data.decision === "approve" ? "approved" : "rejected";
  cand.approvedBy = req.user!.userId;
  cand.approvedAt = now;
  cand.rejectionReason = parsed.data.decision === "reject" ? parsed.data.reason : undefined;
  cand.updatedAt = now;

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: "admin",
    action: `CANDIDATE_${parsed.data.decision.toUpperCase()}D`,
    entityType: "candidate",
    entityId: cand.id,
  });

  res.json({ candidate: cand });
});

// 4. Election Management (Max 8 Candidates, Academic Test Mode Floors, Threshold Key Ceremony, Runoff)
adminRouter.post("/elections", (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    title: z.string().min(4).max(160),
    subtitle: z.string().max(200).default(""),
    description: z.string().min(10).max(2000),
    constituency: z.string().min(2).max(100).default("NA-01 Federal Capital"),
    rules: z.string().max(2000).default("Standard VOTEX constitutional voting rules."),
    candidateIds: z.array(z.string().uuid()).min(2),
    maxRunoffRounds: z.number().int().min(1).max(3).default(2),
    minEligibleVoters: z.number().int().min(3).default(3),
    minSubmittedBallots: z.number().int().min(3).default(3),
    startTime: z.string().datetime(),
    endTime: z.string().datetime(),
    activateImmediately: z.boolean().default(false),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const data = parsed.data;
  if (data.candidateIds.length > 8) {
    res.status(400).json({
      error: "MAX_CANDIDATES_EXCEEDED",
      message: "Maximum 8 candidates are allowed per election round.",
    });
    return;
  }
  if (new Date(data.endTime).getTime() <= new Date(data.startTime).getTime()) {
    res.status(400).json({ error: "INVALID_WINDOW", message: "endTime must be after startTime." });
    return;
  }

  // Ensure all candidates exist and are approved
  const uniqueIds = Array.from(new Set(data.candidateIds));
  if (uniqueIds.length !== data.candidateIds.length) {
    res.status(400).json({ error: "DUPLICATE_CANDIDATES", message: "Duplicate candidates in round." });
    return;
  }
  for (const cid of uniqueIds) {
    const c = store.candidates.get(cid);
    if (!c || c.approvalStatus !== "approved" || !c.isActive) {
      res.status(400).json({
        error: "UNAPPROVED_CANDIDATE",
        message: `Candidate ${cid} is not approved and active.`,
      });
      return;
    }
  }

  // Verify 3 independent Trustees exist
  const trusteeList = Array.from(store.trustees.values())
    .filter((t) => t.isActive)
    .sort((a, b) => a.trusteeSlot - b.trusteeSlot);
  if (trusteeList.length < 3) {
    res.status(400).json({
      error: "INSUFFICIENT_TRUSTEES",
      message: "3 independent active Trustees are required before creating an election.",
    });
    return;
  }

  // Eligible approved voters (excluding candidates of this election)
  const candWallets = new Set(
    uniqueIds.map((cid) => store.candidates.get(cid)!.walletAddress.toLowerCase())
  );
  const eligibleProfiles = Array.from(store.voterProfiles.values()).filter(
    (vp) =>
      vp.verificationStatus === "approved" &&
      !candWallets.has(vp.walletAddress.toLowerCase())
  );

  if (data.activateImmediately && eligibleProfiles.length < data.minEligibleVoters) {
    res.status(400).json({
      error: "MIN_ELIGIBLE_VOTERS_NOT_MET",
      message: `At least ${data.minEligibleVoters} eligible voters are required to activate this election (currently ${eligibleProfiles.length}).`,
    });
    return;
  }

  // Generate fresh X25519 election keypair & split private key into 2-of-3 Shamir shares
  const ceremony = generateElectionThresholdKeys();
  const electionId = uuidv4();
  const now = new Date().toISOString();
  const manifest = blockchainService.getContractManifest();

  store.elections.set(electionId, {
    id: electionId,
    onchainElectionId: store.elections.size + 1,
    title: data.title.trim(),
    subtitle: data.subtitle.trim(),
    description: data.description.trim(),
    constituency: data.constituency.trim(),
    rules: data.rules.trim(),
    status: data.activateImmediately ? "active" : "scheduled",
    currentRound: 1,
    maxRunoffRounds: data.maxRunoffRounds,
    maxCandidates: 8,
    minEligibleVoters: data.minEligibleVoters,
    minSubmittedBallots: data.minSubmittedBallots,
    startTime: data.startTime,
    endTime: data.endTime,
    electionPublicKeyHex: ceremony.electionPublicKeyDerHex,
    chainId: manifest.chainId,
    contractAddress: manifest.activeElectionProxy,
    createdBy: req.user!.userId,
    createdAt: now,
    updatedAt: now,
  });

  // Assign Shamir key shares to the 3 independent Trustees
  ceremony.trusteeShares.forEach((share, idx) => {
    const t = trusteeList[idx];
    store.trusteeElectionShares.push({
      electionId,
      trusteeSlot: share.x,
      trusteeUserId: t.userId,
      shareX: share.x,
      shareYHex: share.yHex,
      commitmentHash: share.commitmentHash,
    });
    store.pushNotification(
      t.userId,
      "trustee_action",
      "New Election Assigned",
      `You have been assigned Trustee Slot #${share.x} for "${data.title}".`,
      { electionId }
    );
  });

  // Bind candidates to slots 0..7
  uniqueIds.forEach((cid, slot) => {
    store.electionCandidates.push({
      id: uuidv4(),
      electionId,
      candidateId: cid,
      roundNumber: 1,
      ballotSlot: slot,
      isActiveInRound: true,
    });
  });

  // Freeze voter eligibility snapshot & issue 1 EVT per eligible voter
  for (const vp of eligibleProfiles) {
    store.voterEligibility.push({
      id: uuidv4(),
      electionId,
      voterProfileId: vp.id,
      userId: vp.userId,
      isEligible: true,
      evtMinted: true,
      createdAt: now,
    });
    vp.evtTokenBalance = "1000000000000000000";
    store.pushNotification(
      vp.userId,
      "election_announcement",
      data.activateImmediately ? "Election Now Open" : "New Election Scheduled",
      `"${data.title}" (${data.constituency}) has been configured with 1 EVT voting right.`,
      { electionId }
    );
  }

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: "admin",
    action: "ELECTION_CREATED",
    entityType: "election",
    entityId: electionId,
    payload: {
      candidateCount: uniqueIds.length,
      eligibleVoters: eligibleProfiles.length,
      minEligibleVoters: data.minEligibleVoters,
      minSubmittedBallots: data.minSubmittedBallots,
    },
  });

  res.status(201).json({ election: serializeElection(electionId, req.user!.userId) });
});

// Close active voting window (moves election to closed_awaiting_tally for 2-of-3 Trustees)
adminRouter.post("/elections/:electionId/close", (req: AuthenticatedRequest, res) => {
  const el = store.elections.get(String(req.params.electionId));
  if (!el) {
    res.status(404).json({ error: "ELECTION_NOT_FOUND", message: "Election not found." });
    return;
  }
  if (el.status !== "active") {
    res.status(400).json({ error: "INVALID_STATE", message: "Only active elections can be closed." });
    return;
  }

  el.status = "closed_awaiting_tally";
  el.endTime = new Date().toISOString();
  el.updatedAt = el.endTime;

  for (const t of store.trustees.values()) {
    store.pushNotification(
      t.userId,
      "election_completed",
      "Voting Closed — Trustee Action Required",
      `"${el.title}" (Round ${el.currentRound}) has closed. At least 2 of 3 Trustees must sign to unlock the tally.`,
      { electionId: el.id, roundNumber: el.currentRound }
    );
  }

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: "admin",
    action: "ELECTION_VOTING_CLOSED",
    entityType: "election",
    entityId: el.id,
    payload: { roundNumber: el.currentRound },
  });

  res.json({ election: serializeElection(el.id) });
});

// Launch Runoff Round after a Tie
adminRouter.post("/elections/:electionId/start-runoff", (req: AuthenticatedRequest, res) => {
  const schema = z.object({
    durationMinutes: z.number().int().min(1).max(10080).default(120),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "VALIDATION_ERROR", details: parsed.error.flatten() });
    return;
  }

  const el = store.elections.get(String(req.params.electionId));
  if (!el) {
    res.status(404).json({ error: "ELECTION_NOT_FOUND", message: "Election not found." });
    return;
  }
  if (el.status !== "runoff_pending") {
    res.status(400).json({ error: "RUNOFF_NOT_PENDING", message: "Election is not awaiting a runoff round." });
    return;
  }

  const prevResult = store.electionResults.find(
    (r) => r.electionId === el.id && r.roundNumber === el.currentRound
  );
  if (!prevResult || !prevResult.isTie || prevResult.tiedCandidateIds.length < 2) {
    res.status(400).json({ error: "NO_TIE_DETECTED", message: "No tied candidates found for runoff." });
    return;
  }

  const nextRound = el.currentRound + 1;
  prevResult.tiedCandidateIds.forEach((cid, slot) => {
    store.electionCandidates.push({
      id: uuidv4(),
      electionId: el.id,
      candidateId: cid,
      roundNumber: nextRound,
      ballotSlot: slot,
      isActiveInRound: true,
    });
  });

  // Re-issue 1 EVT to eligible voters for the runoff round
  for (const ve of store.voterEligibility) {
    if (ve.electionId === el.id && ve.isEligible) {
      const vp = store.voterProfiles.get(ve.voterProfileId);
      if (vp) vp.evtTokenBalance = "1000000000000000000";
    }
  }

  const startMs = Date.now();
  el.currentRound = nextRound;
  el.status = "active";
  el.startTime = new Date(startMs).toISOString();
  el.endTime = new Date(startMs + parsed.data.durationMinutes * 60_000).toISOString();
  el.updatedAt = el.startTime;

  store.appendAuditLog({
    actorUserId: req.user!.userId,
    actorRole: "admin",
    action: "RUNOFF_ROUND_STARTED",
    entityType: "election",
    entityId: el.id,
    payload: { roundNumber: nextRound, tiedCandidatesCount: prevResult.tiedCandidateIds.length },
  });

  res.json({ election: serializeElection(el.id) });
});

// 5. Trustee Management (Read-only status; enforces Admin != Trustee separation)
adminRouter.get("/trustees", (_req, res) => {
  const list = Array.from(store.trustees.values()).map((t) => {
    const u = store.users.get(t.userId);
    const approvals = store.trusteeApprovals.filter((a) => a.trusteeAccountId === t.id);
    return {
      id: t.id,
      trusteeSlot: t.trusteeSlot,
      fullName: u?.fullName || `Trustee ${t.trusteeSlot}`,
      email: u?.email || "",
      walletAddress: t.walletAddress,
      publicKeyHex: t.publicKeyHex,
      isActive: t.isActive,
      completedApprovals: approvals.length,
    };
  });
  res.json({ trustees: list, thresholdPolicy: "2-of-3 Independent Non-Admin Quorum" });
});

// 6. Hash-Chained Audit Logs
adminRouter.get("/audit-logs", (req, res) => {
  const limit = Math.min(Number(req.query.limit || 50), 200);
  res.json({
    logs: store.auditLogs.slice(0, limit),
    total: store.auditLogs.length,
  });
});
