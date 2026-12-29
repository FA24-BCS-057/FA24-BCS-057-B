import { ethers } from "ethers";
import { env } from "../config/env";
import { logger } from "../utils/logger";

const LEGACY_VOTING_READ_ABI = [
  "function getElectionState() view returns (uint8)",
  "function currentRound() view returns (uint256)",
  "function getCandidateCount() view returns (uint256)",
  "function getVoterCount() view returns (uint256)",
  "function owner() view returns (address)",
];

const EVT_READ_ABI = [
  "function balanceOf(address account) view returns (uint256)",
  "function symbol() view returns (string)",
  "function decimals() view returns (uint8)",
];

const VOTEX_TX_ABI = [
  "function registerVoter(bytes32 cnicHash)",
  "function castSealedBallot(uint256 electionId, bytes32 authTokenHash, bytes32 nullifierHash, bytes32 ballotCommitment, bytes32 receiptHash, bytes encryptedBallot)",
  "function submitTrusteeTallyApproval(uint256 electionId, uint32[8] counts, bytes32 tallyRoot, bytes signature)",
];

export class BlockchainService {
  private provider: ethers.JsonRpcProvider;
  private votexInterface: ethers.Interface;

  constructor() {
    this.provider = new ethers.JsonRpcProvider(env.sepoliaRpcUrl, env.sepoliaChainId, {
      staticNetwork: true,
    });
    this.votexInterface = new ethers.Interface(VOTEX_TX_ABI);
  }

  public isValidWalletAddress(address: string): boolean {
    return ethers.isAddress(address);
  }

  public normalizeWalletAddress(address: string): string {
    if (!ethers.isAddress(address)) {
      throw new Error("Invalid Ethereum wallet address.");
    }
    return ethers.getAddress(address);
  }

  public validateSepoliaChainId(chainId: number): boolean {
    return chainId === env.sepoliaChainId;
  }

  public getContractManifest() {
    const activeProxy =
      env.votexElectionProxyAddress !== "0x0000000000000000000000000000000000000000"
        ? env.votexElectionProxyAddress
        : env.legacyEvotingProxyAddress;
    const activeEvt =
      env.votexEvtTokenAddress !== "0x0000000000000000000000000000000000000000"
        ? env.votexEvtTokenAddress
        : env.legacyEvtTokenAddress;

    return {
      network: "Ethereum Sepolia Testnet",
      chainId: env.sepoliaChainId,
      rpcUrl: env.sepoliaRpcUrl,
      explorerBaseUrl: "https://sepolia.etherscan.io",
      activeElectionProxy: activeProxy,
      activeEvtToken: activeEvt,
      legacySrsContracts: {
        eVotingSystemProxy: env.legacyEvotingProxyAddress,
        evtToken: env.legacyEvtTokenAddress,
      },
      votexV2Contracts: {
        votexElectionProxy: env.votexElectionProxyAddress,
        votexEvtToken: env.votexEvtTokenAddress,
        deployed:
          env.votexElectionProxyAddress !== "0x0000000000000000000000000000000000000000",
      },
    };
  }

  /**
   * Queries live Ethereum Sepolia status and legacy SRS contract telemetry when RPC is reachable.
   * Gracefully falls back when offline (e.g. sandboxed test runs).
   */
  public async getNetworkTelemetry() {
    const manifest = this.getContractManifest();
    try {
      const blockNumber = await Promise.race([
        this.provider.getBlockNumber(),
        new Promise<never>((_, reject) =>
          setTimeout(() => reject(new Error("RPC timeout")), 3500)
        ),
      ]);

      const legacyContract = new ethers.Contract(
        env.legacyEvotingProxyAddress,
        LEGACY_VOTING_READ_ABI,
        this.provider
      );
      const [state, round, candidateCount, voterCount] = await Promise.all([
        legacyContract.getElectionState().catch(() => 0n),
        legacyContract.currentRound().catch(() => 0n),
        legacyContract.getCandidateCount().catch(() => 0n),
        legacyContract.getVoterCount().catch(() => 0n),
      ]);

      return {
        connected: true,
        blockNumber,
        chainId: env.sepoliaChainId,
        manifest,
        sepoliaSrsSnapshot: {
          electionState: Number(state),
          currentRound: Number(round),
          candidateCount: Number(candidateCount),
          voterCount: Number(voterCount),
        },
      };
    } catch (err) {
      logger.warn("Sepolia RPC unreachable in current environment; returning manifest only", {
        reason: String(err),
      });
      return {
        connected: false,
        blockNumber: null,
        chainId: env.sepoliaChainId,
        manifest,
        sepoliaSrsSnapshot: null,
      };
    }
  }

  public async getEvtBalance(walletAddress: string): Promise<{
    balanceWei: string;
    balanceFormatted: string;
    source: "sepolia" | "cached";
  }> {
    if (!this.isValidWalletAddress(walletAddress)) {
      throw new Error("Invalid wallet address");
    }
    const tokenAddr = this.getContractManifest().activeEvtToken;
    try {
      const evt = new ethers.Contract(tokenAddr, EVT_READ_ABI, this.provider);
      const bal = (await Promise.race([
        evt.balanceOf(walletAddress),
        new Promise<never>((_, reject) => setTimeout(() => reject(new Error("RPC timeout")), 2500)),
      ])) as bigint;
      return {
        balanceWei: bal.toString(),
        balanceFormatted: ethers.formatEther(bal),
        source: "sepolia",
      };
    } catch {
      return {
        balanceWei: "0",
        balanceFormatted: "0.0",
        source: "cached",
      };
    }
  }

  /**
   * Builds an unsigned EIP-1559 transaction payload so the mobile wallet (WalletConnect / MetaMask)
   * signs the sealed ballot directly — private keys NEVER touch the backend!
   */
  public prepareSealedBallotTransaction(params: {
    onchainElectionId: number;
    authTokenHash: string;
    nullifierHash: string;
    ballotCommitment: string;
    receiptHash: string;
    encryptedBallotHex: string;
  }) {
    const data = this.votexInterface.encodeFunctionData("castSealedBallot", [
      params.onchainElectionId,
      params.authTokenHash,
      params.nullifierHash,
      params.ballotCommitment,
      params.receiptHash,
      params.encryptedBallotHex,
    ]);

    return {
      to: this.getContractManifest().activeElectionProxy,
      chainId: env.sepoliaChainId,
      data,
      estimatedGas: "240000",
      value: "0x0",
    };
  }

  public async getTransactionStatus(txHash: string) {
    if (!/^0x[a-fA-F0-9]{64}$/.test(txHash)) {
      throw new Error("Invalid Ethereum transaction hash");
    }
    try {
      const receipt = await Promise.race([
        this.provider.getTransactionReceipt(txHash),
        new Promise<never>((_, reject) => setTimeout(() => reject(new Error("RPC timeout")), 3000)),
      ]);
      if (!receipt) {
        return { txHash, status: "pending", confirmations: 0, blockNumber: null };
      }
      return {
        txHash,
        status: receipt.status === 1 ? "confirmed" : "reverted",
        blockNumber: receipt.blockNumber,
        gasUsed: receipt.gasUsed.toString(),
        explorerUrl: `https://sepolia.etherscan.io/tx/${txHash}`,
      };
    } catch {
      return {
        txHash,
        status: "unverified_offline",
        blockNumber: null,
        explorerUrl: `https://sepolia.etherscan.io/tx/${txHash}`,
      };
    }
  }
}

export const blockchainService = new BlockchainService();
