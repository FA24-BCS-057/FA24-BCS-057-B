// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

interface IVotexEVT {
    function mint(address voter) external;
    function burn(address from, uint256 amount) external;
    function balanceOf(address account) external view returns (uint256);
}

/**
 * @title VotexElectionSystem
 * @notice UUPS Upgradeable Privacy-Preserving Blockchain E-Voting System.
 *
 *         Extends the approved Pakistan E-Voting SRS architecture (UUPS Proxy +
 *         single-use EVT ERC-20 burnable token + NADRA CNIC hash verification)
 *         with all finalized privacy and governance invariants:
 *           1. Zero plaintext candidate choices on-chain or in emitted events.
 *           2. Single-use EVT token + one-time authorization token hash + nullifier
 *              to mathematically prevent duplicate voting and replay attacks.
 *           3. Hard cap of MAX_CANDIDATES_PER_ROUND = 8.
 *           4. Strict role separation: 3 distinct non-admin Trustees (T1 != T2 != T3),
 *              Admin != Trustee, Admin/Trustees/Candidates cannot vote.
 *           5. Academic Test Mode separate anonymity gates:
 *              minEligibleVoters >= 3 at election start AND
 *              minSubmittedBallots >= 3 before tally decryption/publication.
 *           6. 2-of-3 Trustee threshold ECDSA-verified tally approval.
 *           7. Automatic tie detection -> runoff round up to maxRunoffRounds ->
 *              irreversible DECLARE_VOID (VOID_DEADLOCK_TIE) on final runoff tie.
 */
contract VotexElectionSystem is Initializable, OwnableUpgradeable, UUPSUpgradeable {
    using ECDSA for bytes32;
    using MessageHashUtils for bytes32;

    uint8 public constant MAX_CANDIDATES_PER_ROUND = 8;
    uint8 public constant TRUSTEE_COUNT = 3;
    uint8 public constant TRUSTEE_THRESHOLD = 2;
    uint32 public constant MIN_ANONYMITY_FLOOR = 3;

    IVotexEVT public voteToken;

    // -------------------------------------------------------------------------
    // ENUMS & STRUCTS
    // -------------------------------------------------------------------------
    enum ElectionStatus {
        Draft,
        Active,
        ClosedAwaitingTally,
        RunoffPending,
        Finalized,
        VoidInsufficientTurnout,
        VoidDeadlockTie
    }

    struct VoterRecord {
        bytes32 cnicHash;
        bool isRegistered;
        bool isVerified;
        bool isSuspended;
    }

    struct CandidateRecord {
        uint256 id;
        address wallet;
        string name;
        string partyName;
        bytes32 cnicHash;
        bool isApproved;
        bool isActive;
    }

    struct SealedBallot {
        bytes32 ballotCommitment;
        bytes32 nullifierHash;
        bytes32 receiptHash;
        bytes encryptedBallot;
        uint64 submittedAt;
    }

    struct ElectionConfig {
        uint256 id;
        string title;
        ElectionStatus status;
        uint8 currentRound;
        uint8 maxRunoffRounds;
        uint32 minEligibleVoters;
        uint32 minSubmittedBallots;
        uint32 eligibleVoterCount;
        uint64 startTime;
        uint64 endTime;
        uint256 winningCandidateId; // 0 when void or not finalized
        bytes32 finalTallyRoot;
        bool exists;
    }

    struct RoundState {
        uint8 candidateCount;
        uint256[8] candidateIds;
        uint32 submittedBallots;
        uint8 trusteeApprovalCount;
        bool tallied;
        bool isTie;
        uint32[8] verifiedCounts;
        bytes32 certifiedTallyRoot;
    }

    // -------------------------------------------------------------------------
    // STATE VARIABLES
    // -------------------------------------------------------------------------
    address[3] public trustees;
    mapping(address => bool) public isTrustee;

    mapping(address => VoterRecord) public voters;
    mapping(bytes32 => bool) public usedCnicHashes;
    mapping(bytes32 => bool) public authorizedCnicHashes;
    address[] public voterList;

    CandidateRecord[] public candidates;
    mapping(address => bool) public isCandidateWallet;
    mapping(address => uint256) public candidateIdByWallet;

    uint256 public nextElectionId;
    mapping(uint256 => ElectionConfig) public elections;
    mapping(uint256 => mapping(uint8 => RoundState)) private _roundStates;
    mapping(uint256 => mapping(address => bool)) public isEligibleForElection;
    mapping(uint256 => mapping(uint8 => mapping(address => bool))) public hasVotedInRound;
    mapping(uint256 => mapping(uint8 => mapping(address => bool))) public hasMintedEvtInRound;

    // Anti-replay & anonymity ledgers
    mapping(bytes32 => bool) public consumedAuthTokens;
    mapping(uint256 => mapping(uint8 => mapping(bytes32 => bool))) public usedNullifiers;
    mapping(uint256 => mapping(uint8 => SealedBallot[])) private _sealedBallots;

    // 2-of-3 Trustee threshold tally approvals
    mapping(uint256 => mapping(uint8 => mapping(address => bool))) public trusteeApprovedRound;
    mapping(uint256 => mapping(uint8 => mapping(bytes32 => uint8))) public tallyRootSupportCount;

    // -------------------------------------------------------------------------
    // EVENTS (STRICTLY ZERO PLAINTEXT CANDIDATE CHOICES!)
    // -------------------------------------------------------------------------
    event TrusteesConfigured(address indexed t1, address indexed t2, address indexed t3);
    event VoterRegistered(address indexed voter, bytes32 indexed cnicHash);
    event VoterVerified(address indexed voter);
    event VoterSuspended(address indexed voter, bool suspended);
    event CandidateRegistered(uint256 indexed candidateId, address indexed wallet, string name, string partyName);
    event CandidateApprovalUpdated(uint256 indexed candidateId, bool approved);
    event ElectionCreated(uint256 indexed electionId, string title, uint32 minEligibleVoters, uint32 minSubmittedBallots);
    event ElectionActivated(uint256 indexed electionId, uint8 roundId, uint64 startTime, uint64 endTime);
    event SealedBallotSubmitted(
        uint256 indexed electionId,
        uint8 indexed roundId,
        bytes32 indexed receiptHash,
        bytes32 ballotCommitment
    );
    event TrusteeTallyApproved(
        uint256 indexed electionId,
        uint8 indexed roundId,
        address indexed trustee,
        bytes32 tallyRoot,
        uint8 approvalCount
    );
    event ElectionFinalized(
        uint256 indexed electionId,
        uint8 indexed roundId,
        uint256 winningCandidateId,
        bytes32 tallyRoot
    );
    event RunoffRequired(uint256 indexed electionId, uint8 indexed completedRound, uint8 tiedCount);
    event RunoffStarted(uint256 indexed electionId, uint8 indexed newRound, uint64 startTime, uint64 endTime);
    event ElectionDeclaredVoid(uint256 indexed electionId, uint8 indexed roundId, string reasonCode);

    // -------------------------------------------------------------------------
    // INITIALIZER & UUPS AUTH
    // -------------------------------------------------------------------------
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(
        address tokenAddress,
        address initialOwner,
        address[3] calldata initialTrustees
    ) public initializer {
        require(tokenAddress != address(0), "Invalid EVT token address");
        require(initialOwner != address(0), "Invalid owner address");

        __Ownable_init(initialOwner);
        voteToken = IVotexEVT(tokenAddress);
        _setTrustees(initialTrustees, initialOwner);
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}

    // -------------------------------------------------------------------------
    // 1. TRUSTEE ROLE SEPARATION (3 DISTINCT NON-ADMIN ACCOUNTS)
    // -------------------------------------------------------------------------
    function _setTrustees(address[3] calldata newTrustees, address adminAddr) internal {
        require(
            newTrustees[0] != address(0) &&
            newTrustees[1] != address(0) &&
            newTrustees[2] != address(0),
            "Trustee zero address"
        );
        require(
            newTrustees[0] != newTrustees[1] &&
            newTrustees[0] != newTrustees[2] &&
            newTrustees[1] != newTrustees[2],
            "Trustees must be 3 distinct accounts"
        );
        for (uint8 i = 0; i < TRUSTEE_COUNT; i++) {
            require(newTrustees[i] != adminAddr, "Admin cannot be a trustee");
            require(!voters[newTrustees[i]].isRegistered, "Voter cannot be a trustee");
            require(!isCandidateWallet[newTrustees[i]], "Candidate cannot be a trustee");
        }

        // Clear old trustees
        for (uint8 i = 0; i < TRUSTEE_COUNT; i++) {
            if (trustees[i] != address(0)) {
                isTrustee[trustees[i]] = false;
            }
        }
        // Assign new trustees
        for (uint8 i = 0; i < TRUSTEE_COUNT; i++) {
            trustees[i] = newTrustees[i];
            isTrustee[newTrustees[i]] = true;
        }
        emit TrusteesConfigured(newTrustees[0], newTrustees[1], newTrustees[2]);
    }

    function updateTrustees(address[3] calldata newTrustees) external onlyOwner {
        _setTrustees(newTrustees, owner());
    }

    // -------------------------------------------------------------------------
    // 2. VOTER REGISTRATION & NADRA CNIC VERIFICATION
    // -------------------------------------------------------------------------
    function authorizeCnicHash(bytes32 cnicHash) external onlyOwner {
        require(cnicHash != bytes32(0), "Invalid CNIC hash");
        authorizedCnicHashes[cnicHash] = true;
    }

    function registerVoter(bytes32 cnicHash) external {
        require(cnicHash != bytes32(0), "CNIC hash required");
        require(msg.sender != owner(), "Admin cannot register as voter");
        require(!isTrustee[msg.sender], "Trustee cannot register as voter");
        require(!isCandidateWallet[msg.sender], "Candidate cannot register as voter");
        require(!voters[msg.sender].isRegistered, "Voter already registered");
        require(!usedCnicHashes[cnicHash], "CNIC already registered");

        usedCnicHashes[cnicHash] = true;
        voters[msg.sender] = VoterRecord({
            cnicHash: cnicHash,
            isRegistered: true,
            isVerified: false,
            isSuspended: false
        });
        voterList.push(msg.sender);
        emit VoterRegistered(msg.sender, cnicHash);
    }

    function approveVoter(address voter) external onlyOwner {
        require(voter != address(0), "Invalid voter address");
        require(voters[voter].isRegistered, "Voter not registered");
        require(!voters[voter].isVerified, "Voter already verified");
        require(authorizedCnicHashes[voters[voter].cnicHash], "CNIC not authorized in NADRA");

        voters[voter].isVerified = true;
        emit VoterVerified(voter);
    }

    function setVoterSuspended(address voter, bool suspended) external onlyOwner {
        require(voters[voter].isRegistered, "Voter not registered");
        voters[voter].isSuspended = suspended;
        emit VoterSuspended(voter, suspended);
    }

    // -------------------------------------------------------------------------
    // 3. CANDIDATE REGISTRATION & APPROVAL
    // -------------------------------------------------------------------------
    function addCandidate(
        address wallet,
        string calldata name,
        string calldata partyName,
        bytes32 cnicHash,
        bool autoApprove
    ) external onlyOwner returns (uint256 candidateId) {
        require(wallet != address(0), "Invalid candidate wallet");
        require(wallet != owner(), "Admin cannot be candidate");
        require(!isTrustee[wallet], "Trustee cannot be candidate");
        require(!voters[wallet].isRegistered, "Registered voter cannot be candidate");
        require(!isCandidateWallet[wallet], "Candidate wallet already registered");
        require(bytes(name).length > 0 && bytes(partyName).length > 0, "Name and party required");
        require(cnicHash != bytes32(0) && !usedCnicHashes[cnicHash], "CNIC invalid or used");

        usedCnicHashes[cnicHash] = true;
        candidateId = candidates.length + 1; // 1-based ID so 0 cleanly represents no winner / VOID
        candidates.push(CandidateRecord({
            id: candidateId,
            wallet: wallet,
            name: name,
            partyName: partyName,
            cnicHash: cnicHash,
            isApproved: autoApprove,
            isActive: true
        }));
        isCandidateWallet[wallet] = true;
        candidateIdByWallet[wallet] = candidateId;

        emit CandidateRegistered(candidateId, wallet, name, partyName);
        if (autoApprove) {
            emit CandidateApprovalUpdated(candidateId, true);
        }
    }

    function setCandidateApproval(uint256 candidateId, bool approved) external onlyOwner {
        require(candidateId >= 1 && candidateId <= candidates.length, "Candidate not found");
        candidates[candidateId - 1].isApproved = approved;
        emit CandidateApprovalUpdated(candidateId, approved);
    }

    function getCandidateCount() external view returns (uint256) {
        return candidates.length;
    }

    // -------------------------------------------------------------------------
    // 4. ELECTION CREATION, MAX-8 CANDIDATES, ELIGIBILITY & EVT ISSUANCE
    // -------------------------------------------------------------------------
    function createElection(
        string calldata title,
        uint256[] calldata candidateIds,
        uint8 maxRunoffRounds,
        uint32 minEligibleVoters,
        uint32 minSubmittedBallots
    ) external onlyOwner returns (uint256 electionId) {
        require(bytes(title).length > 0, "Title required");
        require(candidateIds.length >= 2, "Minimum 2 candidates required");
        require(candidateIds.length <= MAX_CANDIDATES_PER_ROUND, "Max 8 candidates per round");
        require(maxRunoffRounds >= 1 && maxRunoffRounds <= 3, "Max runoff rounds must be 1..3");
        require(minEligibleVoters >= MIN_ANONYMITY_FLOOR, "minEligibleVoters must be >= 3");
        require(minSubmittedBallots >= MIN_ANONYMITY_FLOOR, "minSubmittedBallots must be >= 3");

        electionId = ++nextElectionId;
        elections[electionId] = ElectionConfig({
            id: electionId,
            title: title,
            status: ElectionStatus.Draft,
            currentRound: 1,
            maxRunoffRounds: maxRunoffRounds,
            minEligibleVoters: minEligibleVoters,
            minSubmittedBallots: minSubmittedBallots,
            eligibleVoterCount: 0,
            startTime: 0,
            endTime: 0,
            winningCandidateId: 0,
            finalTallyRoot: bytes32(0),
            exists: true
        });

        RoundState storage rs = _roundStates[electionId][1];
        rs.candidateCount = uint8(candidateIds.length);
        for (uint8 i = 0; i < candidateIds.length; i++) {
            uint256 cid = candidateIds[i];
            require(cid >= 1 && cid <= candidates.length, "Candidate not found");
            CandidateRecord storage c = candidates[cid - 1];
            require(c.isApproved && c.isActive, "Candidate must be approved and active");
            // Ensure no duplicate candidate in same round
            for (uint8 k = 0; k < i; k++) {
                require(rs.candidateIds[k] != cid, "Duplicate candidate in round");
            }
            rs.candidateIds[i] = cid;
        }

        emit ElectionCreated(electionId, title, minEligibleVoters, minSubmittedBallots);
    }

    function grantElectionEligibility(uint256 electionId, address[] calldata eligibleVoters) external onlyOwner {
        ElectionConfig storage el = elections[electionId];
        require(el.exists, "Election not found");
        require(el.status == ElectionStatus.Draft, "Eligibility frozen after activation");

        for (uint256 i = 0; i < eligibleVoters.length; i++) {
            address v = eligibleVoters[i];
            require(voters[v].isRegistered && voters[v].isVerified && !voters[v].isSuspended, "Voter not verified");
            require(!isCandidateWallet[v], "Candidate cannot vote in election");
            require(v != owner() && !isTrustee[v], "Admin/Trustee cannot vote");
            if (!isEligibleForElection[electionId][v]) {
                isEligibleForElection[electionId][v] = true;
                el.eligibleVoterCount += 1;
                // Mint 1 EVT token for round 1
                if (!hasMintedEvtInRound[electionId][1][v]) {
                    hasMintedEvtInRound[electionId][1][v] = true;
                    voteToken.mint(v);
                }
            }
        }
    }

    function startElection(uint256 electionId, uint64 durationSeconds) external onlyOwner {
        ElectionConfig storage el = elections[electionId];
        require(el.exists, "Election not found");
        require(el.status == ElectionStatus.Draft, "Election already started");
        require(durationSeconds >= 60, "Duration too short");
        require(el.eligibleVoterCount >= el.minEligibleVoters, "Insufficient eligible voters for anonymity");

        el.startTime = uint64(block.timestamp);
        el.endTime = uint64(block.timestamp) + durationSeconds;
        el.status = ElectionStatus.Active;

        emit ElectionActivated(electionId, el.currentRound, el.startTime, el.endTime);
    }

    // -------------------------------------------------------------------------
    // 5. PRIVACY-PRESERVING SEALED BALLOT CASTING (BURNS 1 EVT + ONE-TIME TOKEN)
    // -------------------------------------------------------------------------
    function castSealedBallot(
        uint256 electionId,
        bytes32 authTokenHash,
        bytes32 nullifierHash,
        bytes32 ballotCommitment,
        bytes32 receiptHash,
        bytes calldata encryptedBallot
    ) external {
        ElectionConfig storage el = elections[electionId];
        require(el.exists, "Election not found");
        require(el.status == ElectionStatus.Active, "Election is not active");
        require(block.timestamp >= el.startTime && block.timestamp <= el.endTime, "Voting window closed");

        uint8 roundId = el.currentRound;
        require(voters[msg.sender].isRegistered && voters[msg.sender].isVerified, "Voter not verified");
        require(!voters[msg.sender].isSuspended, "Voter account suspended");
        require(isEligibleForElection[electionId][msg.sender], "Voter not eligible for this election");
        require(!isCandidateWallet[msg.sender], "Candidates cannot vote");
        require(msg.sender != owner() && !isTrustee[msg.sender], "Governance roles cannot vote");
        require(!hasVotedInRound[electionId][roundId][msg.sender], "Already voted in this round");

        require(authTokenHash != bytes32(0) && !consumedAuthTokens[authTokenHash], "Authorization token invalid or replayed");
        require(nullifierHash != bytes32(0) && !usedNullifiers[electionId][roundId][nullifierHash], "Nullifier already used");
        require(ballotCommitment != bytes32(0) && receiptHash != bytes32(0), "Invalid ballot commitment");
        require(encryptedBallot.length >= 32, "Encrypted ballot payload required");
        require(voteToken.balanceOf(msg.sender) >= 1 * 10 ** 18, "Requires 1 EVT token to vote");

        // Mark participation & consume one-time token + nullifier + burn 1 EVT
        hasVotedInRound[electionId][roundId][msg.sender] = true;
        consumedAuthTokens[authTokenHash] = true;
        usedNullifiers[electionId][roundId][nullifierHash] = true;
        voteToken.burn(msg.sender, 1 * 10 ** 18);

        // Store ONLY anonymous encrypted ballot metadata (zero voter address stored in ballot struct!)
        RoundState storage rs = _roundStates[electionId][roundId];
        rs.submittedBallots += 1;
        _sealedBallots[electionId][roundId].push(SealedBallot({
            ballotCommitment: ballotCommitment,
            nullifierHash: nullifierHash,
            receiptHash: receiptHash,
            encryptedBallot: encryptedBallot,
            submittedAt: uint64(block.timestamp)
        }));

        // Emit ONLY candidate-free, voter-free commitment receipt!
        emit SealedBallotSubmitted(electionId, roundId, receiptHash, ballotCommitment);
    }

    function closeVotingRound(uint256 electionId) external {
        ElectionConfig storage el = elections[electionId];
        require(el.exists, "Election not found");
        require(el.status == ElectionStatus.Active, "Election is not active");
        require(block.timestamp > el.endTime, "Voting window still open");
        el.status = ElectionStatus.ClosedAwaitingTally;
    }

    // -------------------------------------------------------------------------
    // 6. 2-OF-3 TRUSTEE THRESHOLD TALLY CERTIFICATION & DEADLOCK VOID POLICY
    // -------------------------------------------------------------------------
    function computeTallyDigest(
        uint256 electionId,
        uint8 roundId,
        bytes32 tallyRoot,
        uint32[8] calldata counts
    ) public view returns (bytes32) {
        return keccak256(
            abi.encode(
                "VOTEX_TALLY_APPROVAL_V2",
                block.chainid,
                address(this),
                electionId,
                roundId,
                tallyRoot,
                counts
            )
        );
    }

    function submitTrusteeTallyApproval(
        uint256 electionId,
        uint32[8] calldata counts,
        bytes32 tallyRoot,
        bytes calldata signature
    ) external {
        require(isTrustee[msg.sender], "Only appointed trustees may approve tally");
        require(msg.sender != owner(), "Admin cannot approve tally");

        ElectionConfig storage el = elections[electionId];
        require(el.exists, "Election not found");
        if (el.status == ElectionStatus.Active && block.timestamp > el.endTime) {
            el.status = ElectionStatus.ClosedAwaitingTally;
        }
        require(el.status == ElectionStatus.ClosedAwaitingTally, "Election not closed awaiting tally");

        uint8 roundId = el.currentRound;
        RoundState storage rs = _roundStates[electionId][roundId];
        require(rs.submittedBallots >= el.minSubmittedBallots, "Turnout below minSubmittedBallots threshold");
        require(!trusteeApprovedRound[electionId][roundId][msg.sender], "Trustee already approved this round");

        // Validate counts match active candidates and exact ballot sum
        uint32 totalCount = 0;
        for (uint8 i = 0; i < MAX_CANDIDATES_PER_ROUND; i++) {
            if (i >= rs.candidateCount) {
                require(counts[i] == 0, "Non-zero count for empty candidate slot");
            }
            totalCount += counts[i];
        }
        require(totalCount == rs.submittedBallots, "Tally sum mismatch with submitted ballots");

        // Verify cryptographic ECDSA signature from this trustee
        bytes32 digest = computeTallyDigest(electionId, roundId, tallyRoot, counts);
        address recovered = digest.toEthSignedMessageHash().recover(signature);
        require(recovered == msg.sender, "Invalid trustee cryptographic signature");

        trusteeApprovedRound[electionId][roundId][msg.sender] = true;
        rs.trusteeApprovalCount += 1;

        bytes32 countsBindingHash = keccak256(abi.encode(tallyRoot, counts));
        tallyRootSupportCount[electionId][roundId][countsBindingHash] += 1;

        emit TrusteeTallyApproved(electionId, roundId, msg.sender, tallyRoot, rs.trusteeApprovalCount);

        // Publish ONLY once 2-of-3 independent trustees sign the exact same tally!
        if (tallyRootSupportCount[electionId][roundId][countsBindingHash] >= TRUSTEE_THRESHOLD && !rs.tallied) {
            _certifyAndEvaluateRound(el, rs, roundId, counts, tallyRoot);
        }
    }

    function _certifyAndEvaluateRound(
        ElectionConfig storage el,
        RoundState storage rs,
        uint8 roundId,
        uint32[8] calldata counts,
        bytes32 tallyRoot
    ) internal {
        rs.tallied = true;
        rs.verifiedCounts = counts;
        rs.certifiedTallyRoot = tallyRoot;

        uint32 highest = 0;
        uint8 tiedCount = 0;
        uint8 winnerSlot = 0;

        for (uint8 i = 0; i < rs.candidateCount; i++) {
            if (counts[i] > highest) {
                highest = counts[i];
                tiedCount = 1;
                winnerSlot = i;
            } else if (counts[i] == highest && highest > 0) {
                tiedCount += 1;
            }
        }

        if (tiedCount == 1 && highest > 0) {
            rs.isTie = false;
            el.status = ElectionStatus.Finalized;
            el.winningCandidateId = rs.candidateIds[winnerSlot];
            el.finalTallyRoot = tallyRoot;
            emit ElectionFinalized(el.id, roundId, el.winningCandidateId, tallyRoot);
        } else {
            rs.isTie = true;
            uint8 completedRunoffs = roundId - 1;
            if (completedRunoffs >= el.maxRunoffRounds) {
                // Constitutional Deadlock Policy: DECLARE_VOID (never arbitrary winner!)
                el.status = ElectionStatus.VoidDeadlockTie;
                el.winningCandidateId = 0;
                el.finalTallyRoot = tallyRoot;
                emit ElectionDeclaredVoid(el.id, roundId, "DECLARE_VOID_DEADLOCK_TIE");
            } else {
                el.status = ElectionStatus.RunoffPending;
                emit RunoffRequired(el.id, roundId, tiedCount);
            }
        }
    }

    /// @notice Permissionless void finalization when turnout is below `minSubmittedBallots`.
    function finalizeInsufficientTurnout(uint256 electionId) external {
        ElectionConfig storage el = elections[electionId];
        require(el.exists, "Election not found");
        if (el.status == ElectionStatus.Active && block.timestamp > el.endTime) {
            el.status = ElectionStatus.ClosedAwaitingTally;
        }
        require(el.status == ElectionStatus.ClosedAwaitingTally, "Election not awaiting tally");

        RoundState storage rs = _roundStates[electionId][el.currentRound];
        require(rs.submittedBallots < el.minSubmittedBallots, "Turnout threshold was met");

        el.status = ElectionStatus.VoidInsufficientTurnout;
        el.winningCandidateId = 0;
        emit ElectionDeclaredVoid(electionId, el.currentRound, "VOID_INSUFFICIENT_TURNOUT");
    }

    /// @notice Launches a runoff round containing ONLY the tied candidates and mints fresh 1 EVT tokens.
    function startRunoffRound(
        uint256 electionId,
        uint64 durationSeconds,
        address[] calldata eligibleVotersForMint
    ) external onlyOwner {
        ElectionConfig storage el = elections[electionId];
        require(el.exists, "Election not found");
        require(el.status == ElectionStatus.RunoffPending, "Runoff not pending");
        require(durationSeconds >= 60, "Duration too short");

        uint8 prevRound = el.currentRound;
        RoundState storage prevRs = _roundStates[electionId][prevRound];
        uint32 highest = 0;
        for (uint8 i = 0; i < prevRs.candidateCount; i++) {
            if (prevRs.verifiedCounts[i] > highest) {
                highest = prevRs.verifiedCounts[i];
            }
        }

        uint8 nextRound = prevRound + 1;
        RoundState storage nextRs = _roundStates[electionId][nextRound];
        uint8 idx = 0;
        for (uint8 i = 0; i < prevRs.candidateCount; i++) {
            if (prevRs.verifiedCounts[i] == highest) {
                nextRs.candidateIds[idx] = prevRs.candidateIds[i];
                idx++;
            }
        }
        require(idx >= 2 && idx <= MAX_CANDIDATES_PER_ROUND, "Invalid tied candidate set");
        nextRs.candidateCount = idx;

        // Re-issue 1 EVT per eligible voter for the new runoff round
        for (uint256 i = 0; i < eligibleVotersForMint.length; i++) {
            address v = eligibleVotersForMint[i];
            if (isEligibleForElection[electionId][v] && !hasMintedEvtInRound[electionId][nextRound][v]) {
                hasMintedEvtInRound[electionId][nextRound][v] = true;
                voteToken.mint(v);
            }
        }

        el.currentRound = nextRound;
        el.startTime = uint64(block.timestamp);
        el.endTime = uint64(block.timestamp) + durationSeconds;
        el.status = ElectionStatus.Active;

        emit RunoffStarted(electionId, nextRound, el.startTime, el.endTime);
    }

    // -------------------------------------------------------------------------
    // 7. VIEW HELPERS
    // -------------------------------------------------------------------------
    function getRoundSummary(uint256 electionId, uint8 roundId)
        external
        view
        returns (
            uint8 candidateCount,
            uint256[8] memory candidateIds,
            uint32 submittedBallots,
            uint8 trusteeApprovalCount,
            bool tallied,
            bool isTie,
            uint32[8] memory verifiedCounts,
            bytes32 certifiedTallyRoot
        )
    {
        RoundState storage rs = _roundStates[electionId][roundId];
        return (
            rs.candidateCount,
            rs.candidateIds,
            rs.submittedBallots,
            rs.trusteeApprovalCount,
            rs.tallied,
            rs.isTie,
            rs.verifiedCounts,
            rs.certifiedTallyRoot
        );
    }

    function getSealedBallotCount(uint256 electionId, uint8 roundId) external view returns (uint256) {
        return _sealedBallots[electionId][roundId].length;
    }

    function getSealedBallot(uint256 electionId, uint8 roundId, uint256 index)
        external
        view
        returns (SealedBallot memory)
    {
        return _sealedBallots[electionId][roundId][index];
    }

    function getTrustees() external view returns (address[3] memory) {
        return trustees;
    }
}
