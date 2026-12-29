import { ethers, upgrades } from "hardhat";
import * as fs from "fs";
import * as path from "path";

async function main() {
  const signers = await ethers.getSigners();
  const deployer = signers[0];

  const adminAddress = process.env.ADMIN_ADDRESS || deployer.address;
  const trustee1 = process.env.TRUSTEE_1_ADDRESS || signers[1]?.address;
  const trustee2 = process.env.TRUSTEE_2_ADDRESS || signers[2]?.address;
  const trustee3 = process.env.TRUSTEE_3_ADDRESS || signers[3]?.address;

  if (!trustee1 || !trustee2 || !trustee3) {
    throw new Error(
      "TRUSTEE_1_ADDRESS, TRUSTEE_2_ADDRESS, and TRUSTEE_3_ADDRESS must be configured as 3 distinct non-admin wallets."
    );
  }

  console.log("Deploying VOTEX Smart Contracts...");
  console.log("Deployer :", deployer.address);
  console.log("Admin    :", adminAddress);
  console.log("Trustees :", [trustee1, trustee2, trustee3]);

  // 1. Deploy VotexToken (EVT)
  const EVTFactory = await ethers.getContractFactory("VotexToken");
  const evt = await EVTFactory.deploy();
  await evt.waitForDeployment();
  const evtAddress = await evt.getAddress();
  console.log("VotexToken (EVT) deployed:", evtAddress);

  // 2. Deploy VotexElectionSystem UUPS Proxy
  const VotexFactory = await ethers.getContractFactory("VotexElectionSystem");
  const votexProxy = await upgrades.deployProxy(
    VotexFactory,
    [evtAddress, adminAddress, [trustee1, trustee2, trustee3]],
    { kind: "uups", initializer: "initialize" }
  );
  await votexProxy.waitForDeployment();
  const proxyAddress = await votexProxy.getAddress();
  console.log("VotexElectionSystem UUPS Proxy deployed:", proxyAddress);

  // 3. Transfer EVT ownership to proxy so it can mint/burn 1 EVT per voter
  const tx = await evt.transferOwnership(proxyAddress);
  await tx.wait();
  console.log("EVT ownership transferred to VotexElectionSystem proxy.");

  const network = await ethers.provider.getNetwork();
  const deployment = {
    network: network.name,
    chainId: Number(network.chainId),
    votexElectionProxy: proxyAddress,
    votexEvtToken: evtAddress,
    adminAddress,
    trustees: [trustee1, trustee2, trustee3],
    isProxy: true,
    proxyType: "UUPS",
    deployedAt: new Date().toISOString(),
  };

  const outFile = path.join(__dirname, "..", "deployed_addresses.json");
  fs.writeFileSync(outFile, JSON.stringify(deployment, null, 2));
  console.log("Saved deployment manifest:", outFile);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
