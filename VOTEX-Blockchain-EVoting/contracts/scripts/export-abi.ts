import * as fs from "fs";
import * as path from "path";

const artifactsRoot = path.join(__dirname, "..", "artifacts", "contracts");
const targets = [
  path.join(__dirname, "..", "..", "backend", "src", "abis"),
  path.join(__dirname, "..", "..", "mobile", "assets", "abis"),
];

const contracts = [
  { file: "VotexElectionSystem.sol", name: "VotexElectionSystem" },
  { file: "VotexToken.sol", name: "VotexToken" },
];

for (const dir of targets) {
  fs.mkdirSync(dir, { recursive: true });
}

for (const c of contracts) {
  const src = path.join(artifactsRoot, c.file, `${c.name}.json`);
  if (!fs.existsSync(src)) {
    console.warn(`Artifact not found: ${src}. Run npm run compile first.`);
    continue;
  }
  const artifact = JSON.parse(fs.readFileSync(src, "utf8"));
  const abiPayload = JSON.stringify({ contractName: c.name, abi: artifact.abi }, null, 2);
  for (const dir of targets) {
    fs.writeFileSync(path.join(dir, `${c.name}.json`), abiPayload);
  }
  console.log(`Exported ABI for ${c.name}`);
}
