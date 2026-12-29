export type UserRole = "voter" | "admin" | "trustee" | "candidate";
export type AccountStatus = "active" | "suspended" | "revoked";
export type VerificationStatus = "unsubmitted" | "pending" | "approved" | "rejected";
export type ElectionStatus =
  | "draft"
  | "scheduled"
  | "active"
  | "closed_awaiting_tally"
  | "runoff_pending"
  | "finalized"
  | "void_insufficient_turnout"
  | "void_deadlock_tie";

export type NotificationCategory =
  | "registration"
  | "approval"
  | "election_announcement"
  | "election_reminder"
  | "voting_confirmation"
  | "election_completed"
  | "results_published"
  | "trustee_action"
  | "security_alert";

export interface User {
  id: string;
  email: string;
  passwordHash: string;
  fullName: string;
  phone: string;
  role: UserRole;
  status: AccountStatus;
  emailVerified: boolean;
  walletAddress?: string;
  avatarUrl?: string;
  lastLoginAt?: string;
  createdAt: string;
  updatedAt: string;
}

export interface VoterProfile {
  id: string;
  userId: string;
  cnicBlindIndex: string;
  cnicEncrypted: string;
  cnicMasked: string;
  onchainCnicHash: string;
  age: number;
  constituency: string;
  address: string;
  walletAddress: string;
  verificationStatus: VerificationStatus;
  nadraAdapter: string;
  nadraReferenceId?: string;
  nadraVerifiedAt?: string;
  evtTokenBalance: string; // BigInt string in wei (1e18 = 1 EVT)
  onchainRegistered: boolean;
  onchainVerified: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface RegistrationRequest {
  id: string;
  voterProfileId: string;
  userId: string;
  status: VerificationStatus;
  submittedAt: string;
  reviewedBy?: string;
  reviewedAt?: string;
  rejectionReason?: string;
  nadraReferenceId?: string;
  blockchainTxHash?: string;
}

export interface TrusteeAccount {
  id: string;
  userId: string;
  trusteeSlot: 1 | 2 | 3;
  walletAddress: string;
  publicKeyHex: string;
  isActive: boolean;
  createdAt: string;
}

export interface TrusteeElectionShare {
  electionId: string;
  trusteeSlot: 1 | 2 | 3;
  trusteeUserId: string;
  shareX: 1 | 2 | 3;
  shareYHex: string;
  commitmentHash: string;
}

export interface Candidate {
  id: string;
  userId?: string;
  onchainCandidateId?: number;
  fullName: string;
  age: number;
  partyName: string;
  partySlogan: string;
  partyLogoUrl?: string;
  photoUrl?: string;
  address: string;
  manifesto: string;
  qualifications: string;
  walletAddress: string;
  cnicBlindIndex?: string;
  approvalStatus: VerificationStatus;
  approvedBy?: string;
  approvedAt?: string;
  rejectionReason?: string;
  isActive: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface Election {
  id: string;
  onchainElectionId?: number;
  title: string;
  subtitle: string;
  description: string;
  constituency: string;
  rules: string;
  status: ElectionStatus;
  currentRound: number;
  maxRunoffRounds: number;
  maxCandidates: number; // Hard ceiling: 8
  minEligibleVoters: number; // Floor: 3
  minSubmittedBallots: number; // Floor: 3
  startTime: string;
  endTime: string;
  electionPublicKeyHex: string;
  chainId: number;
  contractAddress: string;
  createdBy: string;
  finalizedAt?: string;
  voidReason?: string;
  createdAt: string;
  updatedAt: string;
}

export interface ElectionCandidate {
  id: string;
  electionId: string;
  candidateId: string;
  roundNumber: number;
  ballotSlot: number; // 0..7
  isActiveInRound: boolean;
}

export interface VoterEligibility {
  id: string;
  electionId: string;
  voterProfileId: string;
  userId: string;
  isEligible: boolean;
  evtMinted: boolean;
  evtTxHash?: string;
  createdAt: string;
}

export interface VotingAuthorization {
  id: string;
  electionId: string;
  roundNumber: number;
  userId: string;
  walletAddress: string;
  tokenHash: string;
  nonce: string;
  status: "issued" | "consumed" | "expired" | "revoked";
  expiresAt: string;
  consumedAt?: string;
  createdAt: string;
}

/**
 * STRICT PRIVACY SEPARATION:
 * Records ONLY that a voter participated in a round.
 * ZERO link to ballotId, ballotCommitment, or candidateId!
 */
export interface VoterParticipation {
  id: string;
  electionId: string;
  roundNumber: number;
  userId: string;
  receiptCode: string;
  participatedAt: string;
}

/**
 * STRICT PRIVACY SEPARATION:
 * Anonymous cryptographically sealed ballot.
 * ZERO voterId, ZERO userId, ZERO walletAddress, ZERO plaintext candidateId!
 */
export interface BallotMetadata {
  id: string;
  electionId: string;
  roundNumber: number;
  ballotCommitment: string;
  encryptedBallot: string;
  ballotIv: string;
  ballotAuthTag: string;
  nullifierHash: string;
  receiptHash: string;
  txHash?: string;
  blockNumber?: number;
  submittedAt: string;
}

export interface TrusteeTallyApproval {
  id: string;
  electionId: string;
  roundNumber: number;
  trusteeAccountId: string;
  trusteeSlot: 1 | 2 | 3;
  shareX: 1 | 2 | 3;
  shareYHex: string;
  decryptionShareProof: string;
  signatureHex: string;
  submittedTxHash?: string;
  approvedAt: string;
}

export interface CandidateTallyItem {
  candidateId: string;
  fullName: string;
  partyName: string;
  ballotSlot: number;
  votes: number;
  percentage: number;
}

export interface ElectionResult {
  id: string;
  electionId: string;
  roundNumber: number;
  totalEligibleVoters: number;
  totalSubmittedBallots: number;
  candidateTallies: CandidateTallyItem[];
  winnerCandidateId?: string;
  winnerName?: string;
  isTie: boolean;
  tiedCandidateIds: string[];
  declaredVoid: boolean;
  voidCode?: "VOID_INSUFFICIENT_TURNOUT" | "VOID_DEADLOCK_TIE";
  tallyRootHash?: string;
  trusteeQuorumCount: number;
  publishedTxHash?: string;
  publishedAt: string;
}

export interface NotificationItem {
  id: string;
  userId: string;
  category: NotificationCategory;
  title: string;
  body: string;
  metadata: Record<string, unknown>;
  isRead: boolean;
  createdAt: string;
}

export interface AuditLogEntry {
  id: number;
  actorUserId?: string;
  actorRole: string;
  action: string;
  entityType: string;
  entityId?: string;
  payload: Record<string, unknown>;
  prevHash: string;
  entryHash: string;
  createdAt: string;
}

export interface OtpVerification {
  id: string;
  userId: string;
  email: string;
  purpose: "email_verify" | "password_reset" | "login_2fa";
  codeHash: string;
  expiresAt: string;
  consumedAt?: string;
  createdAt: string;
}

// ============================================================================
// MULTI-LAYER IDENTITY VERIFICATION, BIOMETRICS & ADMIN KYC TYPES
// Strictly separated from ballot_metadata and candidate choices.
// ============================================================================

export type KycState =
  | "NOT_STARTED"
  | "MOBILE_PENDING"
  | "EMAIL_PENDING"
  | "IDENTITY_DOCUMENT_PENDING"
  | "FACE_VERIFICATION_PENDING"
  | "BIOMETRIC_SETUP_PENDING"
  | "OFFICIAL_VERIFICATION_PENDING"
  | "MANUAL_REVIEW"
  | "APPROVED"
  | "REJECTED"
  | "REVERIFICATION_REQUIRED"
  | "SUSPENDED";

export type KycMobileStatus = "pending" | "verified" | "failed";
export type KycEmailStatus = "pending" | "verified" | "failed";
export type KycCnicStatus =
  | "pending"
  | "format_validated"
  | "document_submitted"
  | "manual_review"
  | "official_verified"
  | "failed";
export type KycFaceStatus = "pending" | "passed" | "failed" | "manual_review" | "provider_unconfigured";
export type KycLivenessStatus = "pending" | "passed" | "failed" | "manual_review" | "provider_unconfigured";
export type KycBiometricStatus = "not_enrolled" | "enabled" | "not_available";

export interface KycVerificationRecord {
  id: string;
  userId: string;
  voterProfileId?: string;
  registrationReference: string;
  state: KycState;

  // Factor A: Mobile Number Verification
  mobileStatus: KycMobileStatus;
  mobileE164BlindIndex?: string;
  mobileMasked?: string;
  mobileVerifiedAt?: string;
  mobileProvider?: string;
  mobileProviderRef?: string;

  // Factor B: Email Verification
  emailStatus: KycEmailStatus;
  emailVerifiedAt?: string;
  emailProvider?: string;
  emailProviderRef?: string;

  // Factor C: CNIC / Official Identity
  cnicStatus: KycCnicStatus;
  cnicFormatValid: boolean;
  cnicDocumentSubmittedAt?: string;
  cnicProvider?: string;
  cnicProviderStatus?: string;
  cnicProviderRef?: string;
  cnicOfficialVerifiedAt?: string;

  // Factor D: Live Facial Verification & Liveness Detection
  faceStatus: KycFaceStatus;
  livenessStatus: KycLivenessStatus;
  faceConfidence?: number;
  livenessScore?: number;
  faceProvider?: string;
  faceProviderRef?: string;
  faceFailureReason?: string;
  faceVerifiedAt?: string;

  // Factor E: Device Biometric Authentication (ZERO raw fingerprint images/templates!)
  biometricStatus: KycBiometricStatus;
  biometricMethod: "fingerprint" | "face_id" | "touch_id" | "windows_hello" | "none";
  biometricPlatform?: "android" | "ios" | "windows" | "web";
  biometricEnrolledAt?: string;

  // Consent & Retention
  consentAccepted: boolean;
  consentVersion?: string;
  consentAcceptedAt?: string;
  retentionExpiresAt?: string;

  // Admin Review Metadata
  isFlagged: boolean;
  flagReason?: string;
  additionalDocsRequested: boolean;
  additionalDocsMessage?: string;
  reverificationFactors?: string[];
  adminDecisionReason?: string;
  adminReviewedBy?: string;
  adminReviewedAt?: string;

  createdAt: string;
  updatedAt: string;
}

export interface KycOtpChallenge {
  id: string;
  userId: string;
  channel: "sms" | "email";
  targetMasked: string;
  targetHash: string;
  targetRawDomainOrSuffix: string;
  purpose: "mobile_verify" | "email_verify" | "email_change" | "reverify";
  codeHash: string;
  linkTokenHash?: string;
  attempts: number;
  maxAttempts: number;
  lockedUntil?: string;
  resendAvailableAt: string;
  expiresAt: string;
  consumedAt?: string;
  providerName: string;
  providerMessageId?: string;
  deliveryStatus: string;
  createdAt: string;
}

export interface KycDocumentRecord {
  id: string;
  userId: string;
  kycId: string;
  documentType: "cnic_front" | "cnic_back" | "live_selfie_ephemeral" | "additional_document";
  mimeType: "image/jpeg" | "image/png" | "image/webp";
  sizeBytes: number;
  sha256Digest: string;
  encryptedDataEnvelope: string; // AES-256-GCM encrypted bytes (iv:tag:ct)
  retentionDeleteAt: string;
  deletedAt?: string;
  uploadedAt: string;
}

export interface KycAttemptRecord {
  id: string;
  userId: string;
  kycId: string;
  factor: "mobile" | "email" | "cnic" | "face" | "liveness" | "biometric" | "official_id" | "consent";
  outcome: "initiated" | "passed" | "failed" | "manual_review" | "provider_unconfigured" | "timeout" | "rate_limited";
  providerName: string;
  providerReference?: string;
  confidenceScore?: number;
  failureReason?: string;
  createdAt: string;
}

export interface KycAdminReviewRecord {
  id: string;
  kycId: string;
  applicantUserId: string;
  adminUserId: string;
  adminName: string;
  action:
    | "approve"
    | "reject"
    | "request_documents"
    | "request_reverification"
    | "flag"
    | "unflag"
    | "suspend"
    | "add_note"
    | "unmask_cnic"
    | "view_document";
  reason: string;
  internalNotes?: string;
  previousState: KycState;
  newState: KycState;
  createdAt: string;
}

export interface BiometricStepUpToken {
  tokenHash: string;
  userId: string;
  method: string;
  expiresAt: string;
  consumedAt?: string;
  createdAt: string;
}
