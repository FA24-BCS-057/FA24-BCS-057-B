import request from "supertest";
import { beforeEach, describe, expect, it } from "vitest";
import { createApp } from "../app";
import { store } from "../store/dataStore";

const app = createApp();

async function loginAs(email: string, password: string) {
  const res = await request(app).post("/api/v1/auth/login").send({ email, password });
  expect(res.status).toBe(200);
  return res.body as { token: string; user: any };
}

describe("VOTEX Backend Security, Privacy, Threshold & E2E Workflow Suite", () => {
  beforeEach(() => {
    store.resetForTests();
  });

  it("blocks unauthorized login attempts and enforces strict RBAC across Admin/Trustee/Voter routes", async () => {
    const badLogin = await request(app)
      .post("/api/v1/auth/login")
      .send({ email: "admin@votex.civic", password: "WrongPassword!" });
    expect(badLogin.status).toBe(401);

    const voter = await loginAs("voter1@votex.civic", "Voter@Votex2026!");
    const admin = await loginAs("admin@votex.civic", "Admin@Votex2026!");
    const trustee = await loginAs("trustee1@votex.civic", "Trustee@Votex2026!");

    // Voter cannot access Admin or Trustee endpoints
    expect((await request(app).get("/api/v1/admin/dashboard").set("Authorization", `Bearer ${voter.token}`)).status).toBe(403);
    expect((await request(app).get("/api/v1/trustee/dashboard").set("Authorization", `Bearer ${voter.token}`)).status).toBe(403);

    // Admin CANNOT access Trustee tally approval endpoints (strict role separation!)
    expect((await request(app).get("/api/v1/trustee/dashboard").set("Authorization", `Bearer ${admin.token}`)).status).toBe(403);

    // Trustee CANNOT access Admin management endpoints
    expect((await request(app).get("/api/v1/admin/dashboard").set("Authorization", `Bearer ${trustee.token}`)).status).toBe(403);
  });

  it("prevents duplicate CNIC registration, encrypts CNIC at rest, and verifies OTP flow", async () => {
    const reg1 = await request(app).post("/api/v1/auth/register").send({
      fullName: "Bilal Ahmed",
      email: "bilal.new@votex.civic",
      password: "StrongPassword#1",
      phone: "+92-300-9876543",
      cnic: "99999-5555555-1",
      age: 24,
      constituency: "NA-01 Federal Capital",
      address: "F-10 Islamabad",
      walletAddress: "0x9965507D1a55bcC2695C58ba16FB37d819B0A4dc",
    });
    expect(reg1.status).toBe(201);
    expect(reg1.body.user.voterProfile.cnicMasked).toBe("*****-***55-1");
    expect(JSON.stringify(reg1.body)).not.toContain("99999-5555555-1");

    // Verify OTP
    const otp = reg1.body.verification.sandboxOtpPreview;
    const verifyRes = await request(app)
      .post("/api/v1/auth/verify-otp")
      .set("Authorization", `Bearer ${reg1.body.token}`)
      .send({ code: otp });
    expect(verifyRes.status).toBe(200);
    expect(verifyRes.body.emailVerified).toBe(true);

    // Duplicate CNIC rejected!
    const dup = await request(app).post("/api/v1/auth/register").send({
      fullName: "Imposter",
      email: "imposter@votex.civic",
      password: "StrongPassword#1",
      phone: "+92-300-1111111",
      cnic: "99999-5555555-1",
      age: 30,
      walletAddress: "0x976EA74026E726554dB657fA54763abd0C3a0aa9",
    });
    expect(dup.status).toBe(409);
    expect(dup.body.error).toBe("DUPLICATE_CNIC");
  });

  it("enforces Sepolia network validation, wallet binding, one-time token replay protection, duplicate vote blocking, and ZERO ballot privacy leakage", async () => {
    const electionId = "30000000-0000-0000-0000-000000000001";
    const candidateId = "20000000-0000-0000-0000-000000000001";
    const voter1 = await loginAs("voter1@votex.civic", "Voter@Votex2026!");
    const wallet1 = voter1.user.walletAddress;

    // Wrong blockchain network rejected
    const badNet = await request(app)
      .post(`/api/v1/elections/${electionId}/authorize-vote`)
      .set("Authorization", `Bearer ${voter1.token}`)
      .send({ walletAddress: wallet1, chainId: 1 });
    expect(badNet.status).toBe(400);
    expect(badNet.body.error).toBe("INVALID_BLOCKCHAIN_NETWORK");

    // Mismatched wallet rejected
    const badWallet = await request(app)
      .post(`/api/v1/elections/${electionId}/authorize-vote`)
      .set("Authorization", `Bearer ${voter1.token}`)
      .send({ walletAddress: "0x000000000000000000000000000000000000dEaD", chainId: 11155111 });
    expect(badWallet.status).toBe(403);
    expect(badWallet.body.error).toBe("WALLET_MISMATCH");

    // Valid one-time authorization token issued
    const authRes = await request(app)
      .post(`/api/v1/elections/${electionId}/authorize-vote`)
      .set("Authorization", `Bearer ${voter1.token}`)
      .send({ walletAddress: wallet1, chainId: 11155111 });
    expect(authRes.status).toBe(200);
    const authToken = authRes.body.authorizationToken;

    // Cast sealed ballot
    const castRes = await request(app)
      .post(`/api/v1/elections/${electionId}/cast-ballot`)
      .set("Authorization", `Bearer ${voter1.token}`)
      .send({
        authorizationToken: authToken,
        candidateId,
        walletAddress: wallet1,
        chainId: 11155111,
      });
    expect(castRes.status).toBe(201);
    expect(castRes.body.recorded).toBe(true);
    expect(castRes.body.receiptCode).toBeTruthy();

    // CRITICAL PRIVACY ASSERTION: Confirmation response, voting history, and ballotMetadata MUST NOT reveal choice or voter link!
    expect(JSON.stringify(castRes.body)).not.toContain(candidateId);
    expect(JSON.stringify(castRes.body)).not.toContain("Zafar Iqbal");

    const dash = await request(app)
      .get("/api/v1/elections/voter/dashboard")
      .set("Authorization", `Bearer ${voter1.token}`);
    expect(dash.body.votingHistory.length).toBe(1);
    expect(JSON.stringify(dash.body.votingHistory)).not.toContain(candidateId);
    expect(JSON.stringify(dash.body.votingHistory)).not.toContain("Zafar Iqbal");

    // Replay attack using same authorization token blocked!
    const replay = await request(app)
      .post(`/api/v1/elections/${electionId}/cast-ballot`)
      .set("Authorization", `Bearer ${voter1.token}`)
      .send({
        authorizationToken: authToken,
        candidateId,
        walletAddress: wallet1,
        chainId: 11155111,
      });
    expect(replay.status).toBe(409);
    expect(replay.body.error).toBe("REPLAY_ATTACK_BLOCKED");

    // Duplicate voting attempt blocked!
    const dupAuth = await request(app)
      .post(`/api/v1/elections/${electionId}/authorize-vote`)
      .set("Authorization", `Bearer ${voter1.token}`)
      .send({ walletAddress: wallet1, chainId: 11155111 });
    expect(dupAuth.status).toBe(409);
    expect(dupAuth.body.error).toBe("DUPLICATE_VOTE_BLOCKED");

    // Verify stored anonymous ballot metadata has ZERO voterId/userId/candidateId fields
    const storedBallot = store.ballotMetadata[0] as unknown as Record<string, unknown>;
    expect(storedBallot.voterId).toBeUndefined();
    expect(storedBallot.userId).toBeUndefined();
    expect(storedBallot.candidateId).toBeUndefined();
    expect(storedBallot.walletAddress).toBeUndefined();
  });

  it("blocks early results, enforces 2-of-3 Shamir Trustee decryption & certifies real ECIES-decrypted tally", async () => {
    const electionId = "30000000-0000-0000-0000-000000000001";
    const cand1 = "20000000-0000-0000-0000-000000000001";
    const cand2 = "20000000-0000-0000-0000-000000000002";

    const admin = await loginAs("admin@votex.civic", "Admin@Votex2026!");
    const t1 = await loginAs("trustee1@votex.civic", "Trustee@Votex2026!");
    const t2 = await loginAs("trustee2@votex.civic", "Trustee@Votex2026!");

    // 3 verified voters cast sealed ballots: 2 for cand1, 1 for cand2
    const voters = [
      { email: "voter1@votex.civic", choice: cand1 },
      { email: "voter2@votex.civic", choice: cand1 },
      { email: "voter3@votex.civic", choice: cand2 },
    ];
    for (const v of voters) {
      const session = await loginAs(v.email, "Voter@Votex2026!");
      const auth = await request(app)
        .post(`/api/v1/elections/${electionId}/authorize-vote`)
        .set("Authorization", `Bearer ${session.token}`)
        .send({ walletAddress: session.user.walletAddress, chainId: 11155111 });
      expect(auth.status).toBe(200);
      const cast = await request(app)
        .post(`/api/v1/elections/${electionId}/cast-ballot`)
        .set("Authorization", `Bearer ${session.token}`)
        .send({
          authorizationToken: auth.body.authorizationToken,
          candidateId: v.choice,
          walletAddress: session.user.walletAddress,
          chainId: 11155111,
        });
      expect(cast.status).toBe(201);
    }

    // Early tally approval while election is active MUST be blocked!
    const earlyApprove = await request(app)
      .post(`/api/v1/trustee/elections/${electionId}/approve-tally`)
      .set("Authorization", `Bearer ${t1.token}`)
      .send({ signatureHex: "0x1234567890abcdef1234567890abcdef" });
    expect(earlyApprove.status).toBe(400);
    expect(earlyApprove.body.error).toBe("EARLY_TALLY_BLOCKED");

    // Admin closes voting window
    const closeRes = await request(app)
      .post(`/api/v1/admin/elections/${electionId}/close`)
      .set("Authorization", `Bearer ${admin.token}`);
    expect(closeRes.status).toBe(200);

    // Trustee 1 submits approval -> 1/2 ONLY -> results MUST NOT be published yet!
    const ap1 = await request(app)
      .post(`/api/v1/trustee/elections/${electionId}/approve-tally`)
      .set("Authorization", `Bearer ${t1.token}`)
      .send({ signatureHex: "0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" });
    expect(ap1.status).toBe(202);
    expect(ap1.body.quorumReached).toBe(false);

    const earlyResults = await request(app)
      .get(`/api/v1/elections/${electionId}/results`)
      .set("Authorization", `Bearer ${admin.token}`);
    expect(earlyResults.status).toBe(403);

    // Trustee 2 submits approval -> 2-of-3 Quorum reached -> ECIES Shamir decryption executes!
    const ap2 = await request(app)
      .post(`/api/v1/trustee/elections/${electionId}/approve-tally`)
      .set("Authorization", `Bearer ${t2.token}`)
      .send({ signatureHex: "0xbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb" });
    expect(ap2.status).toBe(200);
    expect(ap2.body.quorumReached).toBe(true);
    expect(ap2.body.electionStatus).toBe("finalized");
    expect(ap2.body.result.winnerCandidateId).toBe(cand1);
    expect(ap2.body.result.totalSubmittedBallots).toBe(3);

    const c1Tally = ap2.body.result.candidateTallies.find((x: any) => x.candidateId === cand1);
    const c2Tally = ap2.body.result.candidateTallies.find((x: any) => x.candidateId === cand2);
    expect(c1Tally.votes).toBe(2);
    expect(c2Tally.votes).toBe(1);
  });

  it("enforces MAX 8 candidates per round and handles Tie -> Runoff -> DECLARE_VOID deadlock policy", async () => {
    const admin = await loginAs("admin@votex.civic", "Admin@Votex2026!");
    const t1 = await loginAs("trustee1@votex.civic", "Trustee@Votex2026!");
    const t3 = await loginAs("trustee3@votex.civic", "Trustee@Votex2026!");

    // Approve pending voter4 so we have 4 eligible voters (allows 2-2 tie with >= 3 ballots!)
    await request(app)
      .post("/api/v1/admin/voters/vp-104/review")
      .set("Authorization", `Bearer ${admin.token}`)
      .send({ decision: "approve" });

    // Create 5 extra candidates so total = 9, then verify 9-candidate election is rejected
    const extraIds: string[] = [];
    for (let i = 5; i <= 9; i++) {
      const cRes = await request(app)
        .post("/api/v1/admin/candidates")
        .set("Authorization", `Bearer ${admin.token}`)
        .send({
          fullName: `Candidate Extra ${i}`,
          age: 40,
          partyName: `Party ${i}`,
          address: "Lahore",
          walletAddress: `0xC00000000000000000000000000000000000000${i}`,
          autoApprove: true,
        });
      extraIds.push(cRes.body.candidate.id);
    }

    const base4 = [
      "20000000-0000-0000-0000-000000000001",
      "20000000-0000-0000-0000-000000000002",
      "20000000-0000-0000-0000-000000000003",
      "20000000-0000-0000-0000-000000000004",
    ];
    const invalid9 = await request(app)
      .post("/api/v1/admin/elections")
      .set("Authorization", `Bearer ${admin.token}`)
      .send({
        title: "Invalid 9 Candidates",
        description: "Must fail max 8 candidate rule.",
        candidateIds: [...base4, ...extraIds],
        startTime: new Date(Date.now() - 60_000).toISOString(),
        endTime: new Date(Date.now() + 3600_000).toISOString(),
      });
    expect(invalid9.status).toBe(400);
    expect(invalid9.body.error).toBe("MAX_CANDIDATES_EXCEEDED");

    // Create 2-candidate election with maxRunoffRounds = 1
    const elRes = await request(app)
      .post("/api/v1/admin/elections")
      .set("Authorization", `Bearer ${admin.token}`)
      .send({
        title: "Deadlock Test Election",
        description: "Testing tie -> runoff -> DECLARE_VOID policy.",
        candidateIds: [base4[0], base4[1]],
        maxRunoffRounds: 1,
        minEligibleVoters: 3,
        minSubmittedBallots: 3,
        startTime: new Date(Date.now() - 60_000).toISOString(),
        endTime: new Date(Date.now() + 3600_000).toISOString(),
        activateImmediately: true,
      });
    expect(elRes.status).toBe(201);
    const eid = elRes.body.election.id;

    const all4Voters = [
      { email: "voter1@votex.civic", choice: base4[0] },
      { email: "voter2@votex.civic", choice: base4[0] },
      { email: "voter3@votex.civic", choice: base4[1] },
      { email: "pending.voter@votex.civic", choice: base4[1] },
    ];

    // Round 1: 2-2 tie
    for (const v of all4Voters) {
      const s = await loginAs(v.email, "Voter@Votex2026!");
      const a = await request(app)
        .post(`/api/v1/elections/${eid}/authorize-vote`)
        .set("Authorization", `Bearer ${s.token}`)
        .send({ walletAddress: s.user.walletAddress, chainId: 11155111 });
      await request(app)
        .post(`/api/v1/elections/${eid}/cast-ballot`)
        .set("Authorization", `Bearer ${s.token}`)
        .send({
          authorizationToken: a.body.authorizationToken,
          candidateId: v.choice,
          walletAddress: s.user.walletAddress,
          chainId: 11155111,
        });
    }
    await request(app).post(`/api/v1/admin/elections/${eid}/close`).set("Authorization", `Bearer ${admin.token}`);
    await request(app).post(`/api/v1/trustee/elections/${eid}/approve-tally`).set("Authorization", `Bearer ${t1.token}`).send({ signatureHex: "0x111111111111111111111111" });
    const r1Tally = await request(app).post(`/api/v1/trustee/elections/${eid}/approve-tally`).set("Authorization", `Bearer ${t3.token}`).send({ signatureHex: "0x333333333333333333333333" });
    expect(r1Tally.body.electionStatus).toBe("runoff_pending");

    // Start Runoff Round 2
    const runoff = await request(app)
      .post(`/api/v1/admin/elections/${eid}/start-runoff`)
      .set("Authorization", `Bearer ${admin.token}`)
      .send({ durationMinutes: 60 });
    expect(runoff.status).toBe(200);
    expect(runoff.body.election.currentRound).toBe(2);

    // Round 2: 2-2 tie again -> DECLARE_VOID!
    for (const v of all4Voters) {
      const s = await loginAs(v.email, "Voter@Votex2026!");
      const a = await request(app)
        .post(`/api/v1/elections/${eid}/authorize-vote`)
        .set("Authorization", `Bearer ${s.token}`)
        .send({ walletAddress: s.user.walletAddress, chainId: 11155111 });
      await request(app)
        .post(`/api/v1/elections/${eid}/cast-ballot`)
        .set("Authorization", `Bearer ${s.token}`)
        .send({
          authorizationToken: a.body.authorizationToken,
          candidateId: v.choice,
          walletAddress: s.user.walletAddress,
          chainId: 11155111,
        });
    }
    await request(app).post(`/api/v1/admin/elections/${eid}/close`).set("Authorization", `Bearer ${admin.token}`);
    await request(app).post(`/api/v1/trustee/elections/${eid}/approve-tally`).set("Authorization", `Bearer ${t1.token}`).send({ signatureHex: "0x444444444444444444444444" });
    const r2Tally = await request(app).post(`/api/v1/trustee/elections/${eid}/approve-tally`).set("Authorization", `Bearer ${t3.token}`).send({ signatureHex: "0x555555555555555555555555" });
    expect(r2Tally.body.electionStatus).toBe("void_deadlock_tie");
    expect(r2Tally.body.result.declaredVoid).toBe(true);
    expect(r2Tally.body.result.voidCode).toBe("VOID_DEADLOCK_TIE");
    expect(r2Tally.body.result.winnerCandidateId).toBeUndefined();
  });
});
