import crypto from "crypto";
import { ethers } from "ethers";
import { env } from "../config/env";

// ============================================================================
// 1. CNIC NORMALIZATION, BLIND INDEXING & AES-256-GCM ENCRYPTION
// ============================================================================

const CNIC_REGEX = /^\d{5}-\d{7}-\d$/;

export function normalizeCnic(raw: string): string {
  const digits = raw.replace(/\D/g, "");
  if (digits.length !== 13) {
    throw new Error("Invalid CNIC format. Expected 13 digits (XXXXX-XXXXXXX-X).");
  }
  const formatted = `${digits.slice(0, 5)}-${digits.slice(5, 12)}-${digits.slice(12)}`;
  if (!CNIC_REGEX.test(formatted)) {
    throw new Error("Invalid CNIC format.");
  }
  return formatted;
}

export function hashCnicBlindIndex(normalizedCnic: string): string {
  return crypto
    .createHmac("sha256", env.cnicHmacPepper)
    .update(normalizedCnic)
    .digest("hex");
}

export function computeOnchainCnicHash(normalizedCnic: string): string {
  return ethers.keccak256(ethers.toUtf8Bytes(normalizedCnic));
}

function getCnicAesKey(): Buffer {
  const buf = Buffer.from(env.cnicAesKeyHex, "hex");
  if (buf.length === 32) return buf;
  return crypto.createHash("sha256").update(env.cnicAesKeyHex).digest();
}

export function encryptCnic(normalizedCnic: string): string {
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv("aes-256-gcm", getCnicAesKey(), iv);
  const ciphertext = Buffer.concat([cipher.update(normalizedCnic, "utf8"), cipher.final()]);
  const authTag = cipher.getAuthTag();
  return `${iv.toString("hex")}:${authTag.toString("hex")}:${ciphertext.toString("hex")}`;
}

export function decryptCnic(envelope: string): string {
  const [ivHex, tagHex, ctHex] = envelope.split(":");
  if (!ivHex || !tagHex || !ctHex) throw new Error("Corrupted CNIC envelope");
  const decipher = crypto.createDecipheriv(
    "aes-256-gcm",
    getCnicAesKey(),
    Buffer.from(ivHex, "hex")
  );
  decipher.setAuthTag(Buffer.from(tagHex, "hex"));
  const plain = Buffer.concat([
    decipher.update(Buffer.from(ctHex, "hex")),
    decipher.final(),
  ]);
  return plain.toString("utf8");
}

export function maskCnicLast4(normalizedCnic: string): string {
  return `*****-***${normalizedCnic.slice(-4)}`;
}

// ============================================================================
// 2. ONE-TIME VOTING AUTHORIZATION TOKENS & HASHES
// ============================================================================

export function generateSecureToken(bytes = 32): string {
  return crypto.randomBytes(bytes).toString("hex");
}

export function sha256Hex(input: string): string {
  return crypto.createHash("sha256").update(input).digest("hex");
}

export function generateOtpCode(): string {
  return String(crypto.randomInt(100000, 999999));
}

// ============================================================================
// 3. GF(256) 2-OF-3 SHAMIR SECRET SHARING FOR THRESHOLD BALLOT DECRYPTION
//    Polynomial over GF(2^8) with irreducible polynomial x^8 + x^4 + x^3 + x + 1 (0x11b)
// ============================================================================

function gfMul(a: number, b: number): number {
  let p = 0;
  let aa = a;
  let bb = b;
  for (let i = 0; i < 8; i++) {
    if ((bb & 1) !== 0) p ^= aa;
    const hiBit = aa & 0x80;
    aa = (aa << 1) & 0xff;
    if (hiBit !== 0) aa ^= 0x1b;
    bb >>= 1;
  }
  return p;
}

function gfPow(base: number, exp: number): number {
  let result = 1;
  let b = base;
  let e = exp;
  while (e > 0) {
    if ((e & 1) !== 0) result = gfMul(result, b);
    b = gfMul(b, b);
    e >>= 1;
  }
  return result;
}

function gfInv(a: number): number {
  if (a === 0) throw new Error("Division by zero in GF(256)");
  return gfPow(a, 254);
}

export interface ShamirShare {
  x: 1 | 2 | 3;
  yHex: string;
  commitmentHash: string;
}

/**
 * Splits a secret Buffer into 3 shares where ANY 2 shares reconstruct the exact secret,
 * and ANY 1 share reveals zero information (information-theoretic 2-of-3 threshold).
 */
export function splitSecret2of3(secret: Buffer): [ShamirShare, ShamirShare, ShamirShare] {
  const len = secret.length;
  const slope = crypto.randomBytes(len);
  const y1 = Buffer.alloc(len);
  const y2 = Buffer.alloc(len);
  const y3 = Buffer.alloc(len);

  for (let i = 0; i < len; i++) {
    const a0 = secret[i];
    const a1 = slope[i];
    // f(x) = a0 + a1*x in GF(256)
    y1[i] = a0 ^ gfMul(a1, 1);
    y2[i] = a0 ^ gfMul(a1, 2);
    y3[i] = a0 ^ gfMul(a1, 3);
  }

  return [
    { x: 1, yHex: y1.toString("hex"), commitmentHash: sha256Hex(`share:1:${y1.toString("hex")}`) },
    { x: 2, yHex: y2.toString("hex"), commitmentHash: sha256Hex(`share:2:${y2.toString("hex")}`) },
    { x: 3, yHex: y3.toString("hex"), commitmentHash: sha256Hex(`share:3:${y3.toString("hex")}`) },
  ];
}

/**
 * Reconstructs the secret from ANY 2 distinct Shamir shares using Lagrange interpolation at x = 0.
 */
export function reconstructSecret2of3(shareA: ShamirShare, shareB: ShamirShare): Buffer {
  if (shareA.x === shareB.x) {
    throw new Error("Two distinct trustee shares are required for reconstruction.");
  }
  const bufA = Buffer.from(shareA.yHex, "hex");
  const bufB = Buffer.from(shareB.yHex, "hex");
  if (bufA.length !== bufB.length) {
    throw new Error("Mismatched share lengths.");
  }

  const x1 = shareA.x;
  const x2 = shareB.x;
  // Lagrange basis at x = 0 in GF(256) (note: addition == subtraction == XOR)
  const denom = x1 ^ x2;
  const invDenom = gfInv(denom);
  const l1 = gfMul(x2, invDenom);
  const l2 = gfMul(x1, invDenom);

  const out = Buffer.alloc(bufA.length);
  for (let i = 0; i < bufA.length; i++) {
    out[i] = gfMul(bufA[i], l1) ^ gfMul(bufB[i], l2);
  }
  return out;
}

// ============================================================================
// 4. ASYMMETRIC THRESHOLD BALLOT ENVELOPE (X25519 ECIES + AES-256-GCM)
//    - Election stores ONLY its X25519 public key.
//    - Election's X25519 private key is IMMEDIATELY split via 2-of-3 Shamir
//      among the 3 independent Trustees and never stored in plaintext!
//    - Ballots are sealed to the election public key using an ephemeral X25519 key.
//    - Neither Admin nor any single Trustee can decrypt any ballot alone!
// ============================================================================

export interface ElectionKeyCeremonyResult {
  electionPublicKeyDerHex: string;
  trusteeShares: [ShamirShare, ShamirShare, ShamirShare];
}

export function generateElectionThresholdKeys(): ElectionKeyCeremonyResult {
  const { publicKey, privateKey } = crypto.generateKeyPairSync("x25519");
  const pubDer = publicKey.export({ type: "spki", format: "der" });
  const privDer = privateKey.export({ type: "pkcs8", format: "der" });

  // Immediately split the PKCS#8 private key into 2-of-3 Shamir shares
  const trusteeShares = splitSecret2of3(privDer);
  // Zero-fill local buffer
  privDer.fill(0);

  return {
    electionPublicKeyDerHex: pubDer.toString("hex"),
    trusteeShares,
  };
}

export interface SealedBallotEnvelope {
  ballotCommitment: string;
  encryptedBallot: string; // ephemPubDerHex:ciphertextHex
  ballotIv: string;
  ballotAuthTag: string;
  receiptHash: string;
}

export function sealBallotToElectionKey(params: {
  electionId: string;
  roundNumber: number;
  candidateSlot: number;
  electionPublicKeyDerHex: string;
}): SealedBallotEnvelope {
  const { electionId, roundNumber, candidateSlot, electionPublicKeyDerHex } = params;
  const electionPubKey = crypto.createPublicKey({
    key: Buffer.from(electionPublicKeyDerHex, "hex"),
    format: "der",
    type: "spki",
  });

  // Ephemeral X25519 keypair per ballot (provides forward secrecy & semantic security)
  const ephem = crypto.generateKeyPairSync("x25519");
  const sharedSecret = crypto.diffieHellman({
    privateKey: ephem.privateKey,
    publicKey: electionPubKey,
  });

  const aesKey = Buffer.from(
    crypto.hkdfSync(
      "sha256",
      sharedSecret,
      Buffer.from(`votex-ballot-${electionId}-r${roundNumber}`, "utf8"),
      Buffer.from("VOTEX-ECIES-AES256GCM-V2", "utf8"),
      32
    )
  );

  const salt = crypto.randomBytes(16).toString("hex");
  const ballotCommitment = ethers.keccak256(
    ethers.solidityPacked(
      ["uint8", "string", "string", "uint8"],
      [candidateSlot, salt, electionId, roundNumber]
    )
  );

  const iv = crypto.randomBytes(12);
  const aad = Buffer.from(`${electionId}:${roundNumber}`, "utf8");
  const cipher = crypto.createCipheriv("aes-256-gcm", aesKey, iv);
  cipher.setAAD(aad);

  const plaintext = JSON.stringify({ slot: candidateSlot, salt });
  const ciphertext = Buffer.concat([cipher.update(plaintext, "utf8"), cipher.final()]);
  const authTag = cipher.getAuthTag();

  const ephemPubDerHex = ephem.publicKey.export({ type: "spki", format: "der" }).toString("hex");
  const receiptHash = ethers.keccak256(
    ethers.toUtf8Bytes(`VOTEX-RECEIPT:${electionId}:${roundNumber}:${ballotCommitment}:${crypto.randomBytes(8).toString("hex")}`)
  );

  // Zero-fill transient key buffers
  sharedSecret.fill(0);
  aesKey.fill(0);

  return {
    ballotCommitment,
    encryptedBallot: `${ephemPubDerHex}:${ciphertext.toString("hex")}`,
    ballotIv: iv.toString("hex"),
    ballotAuthTag: authTag.toString("hex"),
    receiptHash,
  };
}

export function decryptSealedBallotWithReconstructedKey(params: {
  electionId: string;
  roundNumber: number;
  encryptedBallot: string;
  ballotIv: string;
  ballotAuthTag: string;
  ballotCommitment: string;
  reconstructedPrivateKeyDer: Buffer;
}): { slot: number } {
  const {
    electionId,
    roundNumber,
    encryptedBallot,
    ballotIv,
    ballotAuthTag,
    ballotCommitment,
    reconstructedPrivateKeyDer,
  } = params;

  const [ephemPubDerHex, ctHex] = encryptedBallot.split(":");
  if (!ephemPubDerHex || !ctHex) throw new Error("Malformed encrypted ballot");

  const electionPrivKey = crypto.createPrivateKey({
    key: reconstructedPrivateKeyDer,
    format: "der",
    type: "pkcs8",
  });
  const ephemPubKey = crypto.createPublicKey({
    key: Buffer.from(ephemPubDerHex, "hex"),
    format: "der",
    type: "spki",
  });

  const sharedSecret = crypto.diffieHellman({
    privateKey: electionPrivKey,
    publicKey: ephemPubKey,
  });

  const aesKey = Buffer.from(
    crypto.hkdfSync(
      "sha256",
      sharedSecret,
      Buffer.from(`votex-ballot-${electionId}-r${roundNumber}`, "utf8"),
      Buffer.from("VOTEX-ECIES-AES256GCM-V2", "utf8"),
      32
    )
  );

  const decipher = crypto.createDecipheriv(
    "aes-256-gcm",
    aesKey,
    Buffer.from(ballotIv, "hex")
  );
  decipher.setAAD(Buffer.from(`${electionId}:${roundNumber}`, "utf8"));
  decipher.setAuthTag(Buffer.from(ballotAuthTag, "hex"));

  const plain = Buffer.concat([
    decipher.update(Buffer.from(ctHex, "hex")),
    decipher.final(),
  ]).toString("utf8");

  sharedSecret.fill(0);
  aesKey.fill(0);

  const parsed = JSON.parse(plain) as { slot: number; salt: string };
  const expectedCommit = ethers.keccak256(
    ethers.solidityPacked(
      ["uint8", "string", "string", "uint8"],
      [parsed.slot, parsed.salt, electionId, roundNumber]
    )
  );
  if (expectedCommit !== ballotCommitment) {
    throw new Error("Ballot commitment verification failed during threshold tally!");
  }
  return { slot: parsed.slot };
}

export function computeTallyRootHash(
  electionId: string,
  roundNumber: number,
  counts: number[]
): string {
  return ethers.keccak256(
    ethers.toUtf8Bytes(JSON.stringify({ electionId, roundNumber, counts }))
  );
}

export function computeAuditHash(prevHash: string, entry: Record<string, unknown>): string {
  return sha256Hex(`${prevHash}|${JSON.stringify(entry)}`);
}
