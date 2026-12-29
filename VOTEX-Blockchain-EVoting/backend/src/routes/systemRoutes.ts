import { Router } from "express";
import { queryEtherscanSepoliaTx } from "../adapters/externalAdapters";
import { AuthenticatedRequest, requireAuth } from "../middleware/auth";
import { blockchainService } from "../services/blockchainService";
import { getEmailEngineStatus } from "../services/emailService";
import { store } from "../store/dataStore";

export const systemRouter = Router();

systemRouter.get("/health", (_req, res) => {
  res.json({
    service: "VOTEX Civic E-Voting API",
    version: "1.0.0",
    status: "ok",
    persistenceMode: store.persistenceMode,
    emailEngine: getEmailEngineStatus(),
    uptimeSeconds: Math.round(process.uptime()),
    timestamp: new Date().toISOString(),
  });
});

systemRouter.get("/blockchain/manifest", (_req, res) => {
  res.json(blockchainService.getContractManifest());
});

systemRouter.get("/blockchain/telemetry", async (_req, res) => {
  const telemetry = await blockchainService.getNetworkTelemetry();
  res.json(telemetry);
});

systemRouter.get("/blockchain/evt-balance/:walletAddress", requireAuth, async (req, res) => {
  try {
    const balance = await blockchainService.getEvtBalance(String(req.params.walletAddress));
    res.json(balance);
  } catch (err) {
    res.status(400).json({ error: "INVALID_WALLET", message: (err as Error).message });
  }
});

systemRouter.get("/blockchain/tx/:txHash", requireAuth, async (req, res) => {
  try {
    const txHash = String(req.params.txHash);
    const [rpcStatus, etherscan] = await Promise.all([
      blockchainService.getTransactionStatus(txHash),
      queryEtherscanSepoliaTx(txHash),
    ]);
    res.json({ ...rpcStatus, etherscan });
  } catch (err) {
    res.status(400).json({ error: "INVALID_TX_HASH", message: (err as Error).message });
  }
});

// Notification Center
systemRouter.get("/notifications", requireAuth, (req: AuthenticatedRequest, res) => {
  const list = store.notifications.filter((n) => n.userId === req.user!.userId);
  res.json({
    notifications: list,
    unreadCount: list.filter((n) => !n.isRead).length,
  });
});

systemRouter.patch("/notifications/:id/read", requireAuth, (req: AuthenticatedRequest, res) => {
  const item = store.notifications.find(
    (n) => n.id === req.params.id && n.userId === req.user!.userId
  );
  if (!item) {
    res.status(404).json({ error: "NOTIFICATION_NOT_FOUND" });
    return;
  }
  item.isRead = true;
  res.json({ notification: item });
});

systemRouter.post("/notifications/read-all", requireAuth, (req: AuthenticatedRequest, res) => {
  for (const n of store.notifications) {
    if (n.userId === req.user!.userId) n.isRead = true;
  }
  res.json({ updated: true });
});

// OpenAPI 3.0 JSON Specification
export const openApiSpec = {
  openapi: "3.0.3",
  info: {
    title: "VOTEX — The Future of Digital Democracy API",
    version: "1.0.0",
    description:
      "Privacy-preserving Blockchain E-Voting Backend API with Supabase PostgreSQL, Ethereum Sepolia integration, one-time wallet-bound voting tokens, and 2-of-3 Trustee threshold decryption.",
  },
  servers: [{ url: "/api/v1", description: "API v1" }],
  paths: {
    "/system/health": { get: { summary: "Service health & persistence status" } },
    "/system/blockchain/manifest": { get: { summary: "Sepolia contract manifest & ABIs" } },
    "/auth/register": { post: { summary: "Register new citizen voter (NADRA + encrypted CNIC)" } },
    "/auth/login": { post: { summary: "Authenticate Voter, Admin, or Trustee" } },
    "/auth/verify-otp": { post: { summary: "Verify 6-digit email OTP" } },
    "/auth/forgot-password": { post: { summary: "Request password reset OTP" } },
    "/auth/reset-password": { post: { summary: "Complete password reset via OTP" } },
    "/auth/me": { get: { summary: "Get authenticated user profile" } },
    "/elections": { get: { summary: "List elections (filter: all|active|upcoming|completed)" } },
    "/elections/voter/dashboard": { get: { summary: "Aggregated voter dashboard & candidate-free history" } },
    "/elections/{electionId}/authorize-vote": { post: { summary: "Issue one-time wallet-bound voting authorization token" } },
    "/elections/{electionId}/cast-ballot": { post: { summary: "Submit ECIES-sealed ballot (burns 1 EVT, returns candidate-free receipt)" } },
    "/elections/{electionId}/results": { get: { summary: "Get certified election results (requires 2-of-3 Trustee quorum)" } },
    "/admin/dashboard": { get: { summary: "Live election commission statistics" } },
    "/admin/voters": { get: { summary: "Search and filter registered voters" } },
    "/admin/voters/{profileId}/review": { post: { summary: "Approve or reject voter registration & mint 1 EVT" } },
    "/admin/candidates": { get: { summary: "List all candidates" }, post: { summary: "Create candidate" } },
    "/admin/elections": { post: { summary: "Create election (max 8 candidates, 2-of-3 threshold key ceremony)" } },
    "/admin/elections/{electionId}/close": { post: { summary: "Close voting window for Trustee tally" } },
    "/admin/elections/{electionId}/start-runoff": { post: { summary: "Launch runoff round for tied candidates" } },
    "/admin/trustees": { get: { summary: "List 3 independent non-admin Trustees" } },
    "/admin/audit-logs": { get: { summary: "Read tamper-evident hash-chained audit logs" } },
    "/trustee/dashboard": { get: { summary: "Trustee dashboard, key share status & pending quorum actions" } },
    "/trustee/elections/{electionId}/approve-tally": { post: { summary: "Submit cryptographic Trustee approval (2-of-3 releases tally)" } },
    "/trustee/elections/{electionId}/void-insufficient-turnout": { post: { summary: "Finalize low-turnout round as VOID_INSUFFICIENT_TURNOUT" } },
  },
};
