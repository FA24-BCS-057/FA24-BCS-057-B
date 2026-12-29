class VoterProfileModel {
  final String id;
  final String cnicMasked;
  final int age;
  final String constituency;
  final String address;
  final String walletAddress;
  final String verificationStatus;
  final String nadraAdapter;
  final String? nadraReferenceId;
  final String evtTokenBalance;
  final bool onchainVerified;

  const VoterProfileModel({
    required this.id,
    required this.cnicMasked,
    required this.age,
    required this.constituency,
    required this.address,
    required this.walletAddress,
    required this.verificationStatus,
    required this.nadraAdapter,
    this.nadraReferenceId,
    required this.evtTokenBalance,
    required this.onchainVerified,
  });

  double get evtFormatted {
    final big = BigInt.tryParse(evtTokenBalance) ?? BigInt.zero;
    return big / BigInt.from(10).pow(18);
  }

  factory VoterProfileModel.fromJson(Map<String, dynamic> j) => VoterProfileModel(
        id: j['id']?.toString() ?? '',
        cnicMasked: j['cnicMasked']?.toString() ?? '*****-******-*',
        age: (j['age'] as num?)?.toInt() ?? 18,
        constituency: j['constituency']?.toString() ?? 'NA-01',
        address: j['address']?.toString() ?? '',
        walletAddress: j['walletAddress']?.toString() ?? '',
        verificationStatus: j['verificationStatus']?.toString() ?? 'pending',
        nadraAdapter: j['nadraAdapter']?.toString() ?? 'SANDBOX_MOCK',
        nadraReferenceId: j['nadraReferenceId']?.toString(),
        evtTokenBalance: j['evtTokenBalance']?.toString() ?? '0',
        onchainVerified: j['onchainVerified'] == true,
      );
}

class TrusteeProfileModel {
  final String id;
  final int trusteeSlot;
  final String walletAddress;
  final String publicKeyHex;
  final bool isActive;

  const TrusteeProfileModel({
    required this.id,
    required this.trusteeSlot,
    required this.walletAddress,
    required this.publicKeyHex,
    required this.isActive,
  });

  factory TrusteeProfileModel.fromJson(Map<String, dynamic> j) => TrusteeProfileModel(
        id: j['id']?.toString() ?? '',
        trusteeSlot: (j['trusteeSlot'] as num?)?.toInt() ?? 1,
        walletAddress: j['walletAddress']?.toString() ?? '',
        publicKeyHex: j['publicKeyHex']?.toString() ?? '',
        isActive: j['isActive'] != false,
      );
}

class VotexUserModel {
  final String id;
  final String email;
  final String fullName;
  final String phone;
  final String role; // voter | admin | trustee | candidate
  final String status;
  final bool emailVerified;
  final String? walletAddress;
  final VoterProfileModel? voterProfile;
  final TrusteeProfileModel? trusteeProfile;

  const VotexUserModel({
    required this.id,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.status,
    required this.emailVerified,
    this.walletAddress,
    this.voterProfile,
    this.trusteeProfile,
  });

  factory VotexUserModel.fromJson(Map<String, dynamic> j) => VotexUserModel(
        id: j['id']?.toString() ?? '',
        email: j['email']?.toString() ?? '',
        fullName: j['fullName']?.toString() ?? '',
        phone: j['phone']?.toString() ?? '',
        role: j['role']?.toString() ?? 'voter',
        status: j['status']?.toString() ?? 'active',
        emailVerified: j['emailVerified'] == true,
        walletAddress: j['walletAddress']?.toString(),
        voterProfile: j['voterProfile'] is Map<String, dynamic>
            ? VoterProfileModel.fromJson(j['voterProfile'] as Map<String, dynamic>)
            : null,
        trusteeProfile: j['trusteeProfile'] is Map<String, dynamic>
            ? TrusteeProfileModel.fromJson(j['trusteeProfile'] as Map<String, dynamic>)
            : null,
      );
}

class CandidateModel {
  final String id;
  final int ballotSlot;
  final String fullName;
  final int age;
  final String partyName;
  final String partySlogan;
  final String? partyLogoUrl;
  final String? photoUrl;
  final String address;
  final String manifesto;
  final String qualifications;
  final String approvalStatus;
  final String? walletAddress;

  const CandidateModel({
    required this.id,
    this.ballotSlot = 0,
    required this.fullName,
    required this.age,
    required this.partyName,
    required this.partySlogan,
    this.partyLogoUrl,
    this.photoUrl,
    required this.address,
    required this.manifesto,
    required this.qualifications,
    this.approvalStatus = 'approved',
    this.walletAddress,
  });

  factory CandidateModel.fromJson(Map<String, dynamic> j) => CandidateModel(
        id: j['id']?.toString() ?? '',
        ballotSlot: (j['ballotSlot'] as num?)?.toInt() ?? 0,
        fullName: j['fullName']?.toString() ?? '',
        age: (j['age'] as num?)?.toInt() ?? 35,
        partyName: j['partyName']?.toString() ?? '',
        partySlogan: j['partySlogan']?.toString() ?? '',
        partyLogoUrl: j['partyLogoUrl']?.toString(),
        photoUrl: j['photoUrl']?.toString(),
        address: j['address']?.toString() ?? '',
        manifesto: j['manifesto']?.toString() ?? '',
        qualifications: j['qualifications']?.toString() ?? '',
        approvalStatus: j['approvalStatus']?.toString() ?? 'approved',
        walletAddress: j['walletAddress']?.toString(),
      );
}

class CandidateTallyModel {
  final String candidateId;
  final String fullName;
  final String partyName;
  final int votes;
  final double percentage;

  const CandidateTallyModel({
    required this.candidateId,
    required this.fullName,
    required this.partyName,
    required this.votes,
    required this.percentage,
  });

  factory CandidateTallyModel.fromJson(Map<String, dynamic> j) => CandidateTallyModel(
        candidateId: j['candidateId']?.toString() ?? '',
        fullName: j['fullName']?.toString() ?? '',
        partyName: j['partyName']?.toString() ?? '',
        votes: (j['votes'] as num?)?.toInt() ?? 0,
        percentage: (j['percentage'] as num?)?.toDouble() ?? 0,
      );
}

class ElectionResultModel {
  final String id;
  final int roundNumber;
  final int totalEligibleVoters;
  final int totalSubmittedBallots;
  final List<CandidateTallyModel> candidateTallies;
  final String? winnerCandidateId;
  final String? winnerName;
  final bool isTie;
  final bool declaredVoid;
  final String? voidCode;
  final String? tallyRootHash;
  final int trusteeQuorumCount;

  const ElectionResultModel({
    required this.id,
    required this.roundNumber,
    required this.totalEligibleVoters,
    required this.totalSubmittedBallots,
    required this.candidateTallies,
    this.winnerCandidateId,
    this.winnerName,
    required this.isTie,
    required this.declaredVoid,
    this.voidCode,
    this.tallyRootHash,
    required this.trusteeQuorumCount,
  });

  factory ElectionResultModel.fromJson(Map<String, dynamic> j) => ElectionResultModel(
        id: j['id']?.toString() ?? '',
        roundNumber: (j['roundNumber'] as num?)?.toInt() ?? 1,
        totalEligibleVoters: (j['totalEligibleVoters'] as num?)?.toInt() ?? 0,
        totalSubmittedBallots: (j['totalSubmittedBallots'] as num?)?.toInt() ?? 0,
        candidateTallies: (j['candidateTallies'] as List<dynamic>? ?? [])
            .map((e) => CandidateTallyModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        winnerCandidateId: j['winnerCandidateId']?.toString(),
        winnerName: j['winnerName']?.toString(),
        isTie: j['isTie'] == true,
        declaredVoid: j['declaredVoid'] == true,
        voidCode: j['voidCode']?.toString(),
        tallyRootHash: j['tallyRootHash']?.toString(),
        trusteeQuorumCount: (j['trusteeQuorumCount'] as num?)?.toInt() ?? 0,
      );
}

class ElectionModel {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String constituency;
  final String rules;
  final String status;
  final int currentRound;
  final int maxRunoffRounds;
  final int minEligibleVoters;
  final int minSubmittedBallots;
  final DateTime startTime;
  final DateTime endTime;
  final int chainId;
  final String contractAddress;
  final String? voidReason;
  final int eligibleVoters;
  final int submittedBallots;
  final double turnoutPercent;
  final int trusteeApprovals;
  final List<CandidateModel> candidates;
  final List<ElectionResultModel> results;
  final bool viewerIsEligible;
  final bool viewerHasVoted;
  final String? viewerReceiptCode;
  // Trustee-specific fields when viewed from Trustee Console
  final int? myTrusteeSlot;
  final bool myApprovalSubmitted;
  final bool canApproveNow;
  final bool insufficientTurnoutVoidable;

  const ElectionModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.constituency,
    required this.rules,
    required this.status,
    required this.currentRound,
    required this.maxRunoffRounds,
    required this.minEligibleVoters,
    required this.minSubmittedBallots,
    required this.startTime,
    required this.endTime,
    required this.chainId,
    required this.contractAddress,
    this.voidReason,
    required this.eligibleVoters,
    required this.submittedBallots,
    required this.turnoutPercent,
    required this.trusteeApprovals,
    required this.candidates,
    required this.results,
    this.viewerIsEligible = false,
    this.viewerHasVoted = false,
    this.viewerReceiptCode,
    this.myTrusteeSlot,
    this.myApprovalSubmitted = false,
    this.canApproveNow = false,
    this.insufficientTurnoutVoidable = false,
  });

  factory ElectionModel.fromJson(Map<String, dynamic> j) {
    final stats = j['stats'] as Map<String, dynamic>? ?? {};
    final viewer = j['viewerState'] as Map<String, dynamic>? ?? {};
    return ElectionModel(
      id: j['id']?.toString() ?? '',
      title: j['title']?.toString() ?? '',
      subtitle: j['subtitle']?.toString() ?? '',
      description: j['description']?.toString() ?? '',
      constituency: j['constituency']?.toString() ?? 'NA-01',
      rules: j['rules']?.toString() ?? '',
      status: j['status']?.toString() ?? 'scheduled',
      currentRound: (j['currentRound'] as num?)?.toInt() ?? 1,
      maxRunoffRounds: (j['maxRunoffRounds'] as num?)?.toInt() ?? 2,
      minEligibleVoters: (j['minEligibleVoters'] as num?)?.toInt() ?? 3,
      minSubmittedBallots: (j['minSubmittedBallots'] as num?)?.toInt() ?? 3,
      startTime: DateTime.tryParse(j['startTime']?.toString() ?? '') ?? DateTime.now(),
      endTime: DateTime.tryParse(j['endTime']?.toString() ?? '') ??
          DateTime.now().add(const Duration(hours: 24)),
      chainId: (j['chainId'] as num?)?.toInt() ?? 11155111,
      contractAddress: j['contractAddress']?.toString() ?? '',
      voidReason: j['voidReason']?.toString(),
      eligibleVoters: (stats['eligibleVoters'] as num?)?.toInt() ?? 0,
      submittedBallots: (stats['submittedBallots'] as num?)?.toInt() ?? 0,
      turnoutPercent: (stats['turnoutPercent'] as num?)?.toDouble() ?? 0,
      trusteeApprovals: (stats['trusteeApprovals'] as num?)?.toInt() ?? 0,
      candidates: (j['candidates'] as List<dynamic>? ?? [])
          .map((e) => CandidateModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      results: (j['results'] as List<dynamic>? ?? [])
          .map((e) => ElectionResultModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      viewerIsEligible: viewer['isEligible'] == true,
      viewerHasVoted: viewer['hasVotedInCurrentRound'] == true,
      viewerReceiptCode: viewer['receiptCode']?.toString(),
      myTrusteeSlot: (j['myTrusteeSlot'] as num?)?.toInt(),
      myApprovalSubmitted: j['myApprovalSubmitted'] == true,
      canApproveNow: j['canApproveNow'] == true,
      insufficientTurnoutVoidable: j['insufficientTurnoutVoidable'] == true,
    );
  }
}

/// Strictly candidate-free voting history entry.
class VotingHistoryModel {
  final String electionId;
  final String electionTitle;
  final int roundNumber;
  final String receiptCode;
  final DateTime participatedAt;

  const VotingHistoryModel({
    required this.electionId,
    required this.electionTitle,
    required this.roundNumber,
    required this.receiptCode,
    required this.participatedAt,
  });

  factory VotingHistoryModel.fromJson(Map<String, dynamic> j) => VotingHistoryModel(
        electionId: j['electionId']?.toString() ?? '',
        electionTitle: j['electionTitle']?.toString() ?? '',
        roundNumber: (j['roundNumber'] as num?)?.toInt() ?? 1,
        receiptCode: j['receiptCode']?.toString() ?? '',
        participatedAt:
            DateTime.tryParse(j['participatedAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

class BallotReceiptModel {
  final String electionId;
  final int roundNumber;
  final String receiptCode;
  final String receiptHash;
  final String ballotCommitment;
  final String submittedAt;
  final String evtBurned;
  final String privacyGuarantee;

  const BallotReceiptModel({
    required this.electionId,
    required this.roundNumber,
    required this.receiptCode,
    required this.receiptHash,
    required this.ballotCommitment,
    required this.submittedAt,
    required this.evtBurned,
    required this.privacyGuarantee,
  });

  factory BallotReceiptModel.fromJson(Map<String, dynamic> j) => BallotReceiptModel(
        electionId: j['electionId']?.toString() ?? '',
        roundNumber: (j['roundNumber'] as num?)?.toInt() ?? 1,
        receiptCode: j['receiptCode']?.toString() ?? '',
        receiptHash: j['receiptHash']?.toString() ?? '',
        ballotCommitment: j['ballotCommitment']?.toString() ?? '',
        submittedAt: j['submittedAt']?.toString() ?? '',
        evtBurned: j['evtBurned']?.toString() ?? '1.0 EVT',
        privacyGuarantee: j['privacyGuarantee']?.toString() ??
            'Your selection is cryptographically sealed and never revealed.',
      );
}

class NotificationModel {
  final String id;
  final String category;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> j) => NotificationModel(
        id: j['id']?.toString() ?? '',
        category: j['category']?.toString() ?? 'election_announcement',
        title: j['title']?.toString() ?? '',
        body: j['body']?.toString() ?? '',
        isRead: j['isRead'] == true,
        createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

class AuditLogModel {
  final int id;
  final String actorRole;
  final String action;
  final String entityType;
  final String? entityId;
  final String entryHash;
  final DateTime createdAt;

  const AuditLogModel({
    required this.id,
    required this.actorRole,
    required this.action,
    required this.entityType,
    this.entityId,
    required this.entryHash,
    required this.createdAt,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> j) => AuditLogModel(
        id: (j['id'] as num?)?.toInt() ?? 0,
        actorRole: j['actorRole']?.toString() ?? 'system',
        action: j['action']?.toString() ?? '',
        entityType: j['entityType']?.toString() ?? '',
        entityId: j['entityId']?.toString(),
        entryHash: j['entryHash']?.toString() ?? '',
        createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? '') ?? DateTime.now(),
      );
}
