import { expect } from "chai";
import { ethers, upgrades } from "hardhat";
import { time } from "@nomicfoundation/hardhat-network-helpers";

describe("VotexElectionSystem — Security, Privacy, Token, Trustee & Deadlock Suite", function () {
  let evt: any;
  let votex: any;
  let admin: any;
  let trustee1: any;
  let trustee2: any;
  let trustee3: any;
  let voters: any[];
  let candidates: any[];

  async function signTally(
    signer: any,
    electionId: number,
    roundId: number,
    tallyRoot: string,
    counts: number[]
  ) {
    const digest = await votex.computeTallyDigest(electionId, roundId, tallyRoot, counts);
    return signer.signMessage(ethers.getBytes(digest));
  }

  function makeBallotPayload(electionId: number, roundId: number, salt: string) {
    const authTokenHash = ethers.keccak256(ethers.toUtf8Bytes(`auth-${electionId}-${roundId}-${salt}`));
    const nullifierHash = ethers.keccak256(ethers.toUtf8Bytes(`null-${electionId}-${roundId}-${salt}`));
    const ballotCommitment = ethers.keccak256(ethers.toUtf8Bytes(`commit-${electionId}-${roundId}-${salt}`));
    const receiptHash = ethers.keccak256(ethers.toUtf8Bytes(`receipt-${electionId}-${roundId}-${salt}`));
    const encryptedBallot = ethers.hexlify(ethers.toUtf8Bytes(`AES256GCM_SEALED_BALLOT_PAYLOAD_${salt}_VOTEX`));
    return { authTokenHash, nullifierHash, ballotCommitment, receiptHash, encryptedBallot };
  }

  beforeEach(async function () {
    const signers = await ethers.getSigners();
    admin = signers[0];
    trustee1 = signers[1];
    trustee2 = signers[2];
    trustee3 = signers[3];
    voters = [signers[4], signers[5], signers[6], signers[7]];
    candidates = [signers[8], signers[9], signers[10], signers[11], signers[12], signers[13], signers[14], signers[15], signers[16]];

    const EVTFactory = await ethers.getContractFactory("VotexToken");
    evt = await EVTFactory.deploy();
    await evt.waitForDeployment();

    const VotexFactory = await ethers.getContractFactory("VotexElectionSystem");
    votex = await upgrades.deployProxy(
      VotexFactory,
      [await evt.getAddress(), admin.address, [trustee1.address, trustee2.address, trustee3.address]],
      { kind: "uups" }
    );
    await votex.waitForDeployment();
    await evt.transferOwnership(await votex.getAddress());
  });

  async function registerAndVerifyVoters(count: number) {
    const verified: any[] = [];
    for (let i = 0; i < count; i++) {
      const cnicHash = ethers.keccak256(ethers.toUtf8Bytes(`99999-100000${i}-1`));
      await votex.authorizeCnicHash(cnicHash);
      await votex.connect(voters[i]).registerVoter(cnicHash);
      await votex.approveVoter(voters[i].address);
      verified.push(voters[i]);
    }
    return verified;
  }

  async function registerApprovedCandidates(count: number) {
    const ids: number[] = [];
    for (let i = 0; i < count; i++) {
      const cnicHash = ethers.keccak256(ethers.toUtf8Bytes(`88888-200000${i}-1`));
      await votex.addCandidate(candidates[i].address, `Candidate ${i + 1}`, `Party ${i + 1}`, cnicHash, true);
      ids.push(i + 1);
    }
    return ids;
  }

  it("enforces strict role separation: Admin cannot be Trustee, Trustees must be 3 distinct accounts", async function () {
    const VotexFactory = await ethers.getContractFactory("VotexElectionSystem");
    await expect(
      upgrades.deployProxy(VotexFactory, [await evt.getAddress(), admin.address, [admin.address, trustee2.address, trustee3.address]], { kind: "uups" })
    ).to.be.revertedWith("Admin cannot be a trustee");

    await expect(
      upgrades.deployProxy(VotexFactory, [await evt.getAddress(), admin.address, [trustee1.address, trustee1.address, trustee3.address]], { kind: "uups" })
    ).to.be.revertedWith("Trustees must be 3 distinct accounts");
  });

  it("prevents duplicate CNIC registration, prevents Admin/Trustee/Candidate from registering as voters", async function () {
    const cnicHash = ethers.keccak256(ethers.toUtf8Bytes("99999-7777777-1"));
    await votex.connect(voters[0]).registerVoter(cnicHash);

    await expect(votex.connect(voters[1]).registerVoter(cnicHash)).to.be.revertedWith("CNIC already registered");
    await expect(votex.connect(admin).registerVoter(ethers.keccak256(ethers.toUtf8Bytes("99999-1111111-1")))).to.be.revertedWith("Admin cannot register as voter");
    await expect(votex.connect(trustee1).registerVoter(ethers.keccak256(ethers.toUtf8Bytes("99999-2222222-1")))).to.be.revertedWith("Trustee cannot register as voter");

    await registerApprovedCandidates(1);
    await expect(votex.connect(candidates[0]).registerVoter(ethers.keccak256(ethers.toUtf8Bytes("99999-3333333-1")))).to.be.revertedWith("Candidate cannot register as voter");
  });

  it("enforces MAX_CANDIDATES_PER_ROUND = 8 and rejects 9th candidate", async function () {
    const ids9 = await registerApprovedCandidates(9);
    await expect(votex.createElection("9-Candidate Attempt", ids9, 2, 3, 3)).to.be.revertedWith("Max 8 candidates per round");

    const ids8 = ids9.slice(0, 8);
    await votex.createElection("8-Candidate Valid Election", ids8, 2, 3, 3);
    const el = await votex.elections(1);
    expect(el.exists).to.equal(true);
  });

  it("enforces Academic Test Mode anonymity floors (minEligibleVoters >= 3, minSubmittedBallots >= 3)", async function () {
    const ids = await registerApprovedCandidates(2);
    await expect(votex.createElection("Low Eligible", ids, 1, 2, 3)).to.be.revertedWith("minEligibleVoters must be >= 3");
    await expect(votex.createElection("Low Ballots", ids, 1, 3, 2)).to.be.revertedWith("minSubmittedBallots must be >= 3");

    await votex.createElection("Academic Test Election", ids, 1, 3, 3);
    const v2 = await registerAndVerifyVoters(2);
    await votex.grantElectionEligibility(1, v2.map((v) => v.address));
    await expect(votex.startElection(1, 300)).to.be.revertedWith("Insufficient eligible voters for anonymity");
  });

  it("executes EVT token lifecycle (soulbound mint -> atomic burn on vote) and blocks duplicate & replay attacks", async function () {
    const ids = await registerApprovedCandidates(2);
    const verified = await registerAndVerifyVoters(3);
    await votex.createElection("Token Lifecycle Election", ids, 1, 3, 3);
    await votex.grantElectionEligibility(1, verified.map((v) => v.address));

    // Verify 1 EVT minted and soulbound (cannot transfer to another citizen)
    expect(await evt.balanceOf(verified[0].address)).to.equal(ethers.parseEther("1"));
    await expect(evt.connect(verified[0]).transfer(verified[1].address, ethers.parseEther("1"))).to.be.revertedWithCustomError(evt, "TokenTransferRestricted");

    await votex.startElection(1, 300);

    const p1 = makeBallotPayload(1, 1, "voter0");
    await expect(
      votex.connect(verified[0]).castSealedBallot(1, p1.authTokenHash, p1.nullifierHash, p1.ballotCommitment, p1.receiptHash, p1.encryptedBallot)
    ).to.emit(votex, "SealedBallotSubmitted").withArgs(1, 1, p1.receiptHash, p1.ballotCommitment);

    // 1 EVT burned atomically
    expect(await evt.balanceOf(verified[0].address)).to.equal(0n);

    // Duplicate voting attempt by same voter blocked
    const p1b = makeBallotPayload(1, 1, "voter0-dup");
    await expect(
      votex.connect(verified[0]).castSealedBallot(1, p1b.authTokenHash, p1b.nullifierHash, p1b.ballotCommitment, p1b.receiptHash, p1b.encryptedBallot)
    ).to.be.revertedWith("Already voted in this round");

    // Replayed authorization token by another voter blocked
    const p2 = makeBallotPayload(1, 1, "voter1");
    await expect(
      votex.connect(verified[1]).castSealedBallot(1, p1.authTokenHash, p2.nullifierHash, p2.ballotCommitment, p2.receiptHash, p2.encryptedBallot)
    ).to.be.revertedWith("Authorization token invalid or replayed");
  });

  it("enforces 2-of-3 Trustee Threshold, blocks early results & single-trustee release, and certifies winner on 2nd signature", async function () {
    const ids = await registerApprovedCandidates(2);
    const verified = await registerAndVerifyVoters(3);
    await votex.createElection("National Assembly Election", ids, 2, 3, 3);
    await votex.grantElectionEligibility(1, verified.map((v) => v.address));
    await votex.startElection(1, 300);

    for (let i = 0; i < 3; i++) {
      const p = makeBallotPayload(1, 1, `v-${i}`);
      await votex.connect(verified[i]).castSealedBallot(1, p.authTokenHash, p.nullifierHash, p.ballotCommitment, p.receiptHash, p.encryptedBallot);
    }

    const counts = [2, 1, 0, 0, 0, 0, 0, 0];
    const tallyRoot = ethers.keccak256(ethers.toUtf8Bytes("tally-root-r1"));
    const sig1 = await signTally(trustee1, 1, 1, tallyRoot, counts);
    const sig2 = await signTally(trustee2, 1, 1, tallyRoot, counts);

    // Early results submission before window closes MUST fail
    await expect(votex.connect(trustee1).submitTrusteeTallyApproval(1, counts, tallyRoot, sig1)).to.be.revertedWith("Election not closed awaiting tally");

    // Advance past voting window
    await time.increase(305);

    // Non-trustee (Admin) cannot submit tally approval
    const adminSig = await signTally(admin, 1, 1, tallyRoot, counts);
    await expect(votex.connect(admin).submitTrusteeTallyApproval(1, counts, tallyRoot, adminSig)).to.be.revertedWith("Only appointed trustees may approve tally");

    // Trustee 1 submits -> election MUST NOT finalize yet (only 1 of 3)
    await votex.connect(trustee1).submitTrusteeTallyApproval(1, counts, tallyRoot, sig1);
    let el = await votex.elections(1);
    expect(el.status).to.equal(2n); // ClosedAwaitingTally

    // Trustee 2 submits matching signed tally -> reaches 2-of-3 quorum -> Finalized!
    await expect(votex.connect(trustee2).submitTrusteeTallyApproval(1, counts, tallyRoot, sig2))
      .to.emit(votex, "ElectionFinalized")
      .withArgs(1, 1, 1, tallyRoot);

    el = await votex.elections(1);
    expect(el.status).to.equal(4n); // Finalized
    expect(el.winningCandidateId).to.equal(1n);
  });

  it("blocks decryption on low turnout (< minSubmittedBallots) and voids cleanly as VOID_INSUFFICIENT_TURNOUT", async function () {
    const ids = await registerApprovedCandidates(2);
    const verified = await registerAndVerifyVoters(3);
    await votex.createElection("Low Turnout Election", ids, 1, 3, 3);
    await votex.grantElectionEligibility(1, verified.map((v) => v.address));
    await votex.startElection(1, 120);

    // Only 2 ballots cast (< 3 minSubmittedBallots)
    for (let i = 0; i < 2; i++) {
      const p = makeBallotPayload(1, 1, `low-${i}`);
      await votex.connect(verified[i]).castSealedBallot(1, p.authTokenHash, p.nullifierHash, p.ballotCommitment, p.receiptHash, p.encryptedBallot);
    }

    await time.increase(125);

    const counts = [1, 1, 0, 0, 0, 0, 0, 0];
    const tallyRoot = ethers.keccak256(ethers.toUtf8Bytes("low-turnout-root"));
    const sig1 = await signTally(trustee1, 1, 1, tallyRoot, counts);
    await expect(votex.connect(trustee1).submitTrusteeTallyApproval(1, counts, tallyRoot, sig1))
      .to.be.revertedWith("Turnout below minSubmittedBallots threshold");

    await expect(votex.finalizeInsufficientTurnout(1))
      .to.emit(votex, "ElectionDeclaredVoid")
      .withArgs(1, 1, "VOID_INSUFFICIENT_TURNOUT");

    const el = await votex.elections(1);
    expect(el.status).to.equal(5n); // VoidInsufficientTurnout
    expect(el.winningCandidateId).to.equal(0n);
  });

  it("handles tie -> runoff -> final runoff tie -> irreversible DECLARE_VOID (VOID_DEADLOCK_TIE)", async function () {
    const ids = await registerApprovedCandidates(2);
    const verified = await registerAndVerifyVoters(4);
    await votex.createElection("Deadlock Runoff Election", ids, 1, 3, 3); // maxRunoffRounds = 1
    await votex.grantElectionEligibility(1, verified.map((v) => v.address));
    await votex.startElection(1, 120);

    // Round 1: 4 ballots cast -> 2-2 tie
    for (let i = 0; i < 4; i++) {
      const p = makeBallotPayload(1, 1, `r1-${i}`);
      await votex.connect(verified[i]).castSealedBallot(1, p.authTokenHash, p.nullifierHash, p.ballotCommitment, p.receiptHash, p.encryptedBallot);
    }
    await time.increase(125);

    const tieCounts = [2, 2, 0, 0, 0, 0, 0, 0];
    const r1Root = ethers.keccak256(ethers.toUtf8Bytes("tie-r1"));
    await votex.connect(trustee1).submitTrusteeTallyApproval(1, tieCounts, r1Root, await signTally(trustee1, 1, 1, r1Root, tieCounts));
    await expect(votex.connect(trustee2).submitTrusteeTallyApproval(1, tieCounts, r1Root, await signTally(trustee2, 1, 1, r1Root, tieCounts)))
      .to.emit(votex, "RunoffRequired")
      .withArgs(1, 1, 2);

    let el = await votex.elections(1);
    expect(el.status).to.equal(3n); // RunoffPending

    // Launch Runoff Round 2 & mint fresh EVT tokens
    await votex.startRunoffRound(1, 120, verified.map((v) => v.address));
    for (let i = 0; i < 4; i++) {
      const p = makeBallotPayload(1, 2, `r2-${i}`);
      await votex.connect(verified[i]).castSealedBallot(1, p.authTokenHash, p.nullifierHash, p.ballotCommitment, p.receiptHash, p.encryptedBallot);
    }
    await time.increase(125);

    // Round 2 also ends in 2-2 tie -> hits maxRunoffRounds (1) -> DECLARE_VOID!
    const r2Root = ethers.keccak256(ethers.toUtf8Bytes("tie-r2"));
    await votex.connect(trustee1).submitTrusteeTallyApproval(1, tieCounts, r2Root, await signTally(trustee1, 1, 2, r2Root, tieCounts));
    await expect(votex.connect(trustee3).submitTrusteeTallyApproval(1, tieCounts, r2Root, await signTally(trustee3, 1, 2, r2Root, tieCounts)))
      .to.emit(votex, "ElectionDeclaredVoid")
      .withArgs(1, 2, "DECLARE_VOID_DEADLOCK_TIE");

    el = await votex.elections(1);
    expect(el.status).to.equal(6n); // VoidDeadlockTie
    expect(el.winningCandidateId).to.equal(0n);
  });
});
