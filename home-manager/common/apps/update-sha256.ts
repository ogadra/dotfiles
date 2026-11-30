import { createHash } from "node:crypto";
import { readFile, writeFile } from "node:fs/promises";

interface Asset {
  name: string;
}

const file = process.argv[2];
if (file === undefined) {
  throw new Error("usage: node update-sha256.ts <default.nix>");
}
let source = await readFile(file, "utf8");

function binding(name: string): string {
  const value = new RegExp(`^\\s*${name} = "([^"]*)";`, "m").exec(source)?.[1];
  if (value === undefined) {
    throw new Error(`${file} has no ${name}`);
  }
  return value;
}

function setBinding(name: string, value: string): void {
  source = source.replace(new RegExp(`^(\\s*${name} = ")[^"]*(";)`, "m"), `$1${value}$2`);
}

const kind = /^\s*dmgUrl = /m.test(source) ? "dmg" : "zip";
const version = binding("version");
let template = binding(`${kind}Url`).replaceAll("${version}", version);

if (template.includes("${build}")) {
  const match = /^https:\/\/github\.com\/([^/]+\/[^/]+)\/releases\/download\/([^/]+)\/(.+)$/.exec(template);
  if (match === null) {
    throw new Error(`${file} builds a non-GitHub URL from build`);
  }
  const [, repo, tag, assetTemplate] = match;
  const response = await fetch(`https://api.github.com/repos/${repo}/releases/tags/${tag}`);
  if (!response.ok) {
    throw new Error(`release ${tag} of ${repo} returned HTTP ${response.status}`);
  }
  const { assets }: { assets: Asset[] } = await response.json();
  const [before, after] = assetTemplate.split("${build}").map((part) => part.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"));
  const pattern = new RegExp(`^${before}(.+)${after}$`);
  const build = assets.map((asset) => pattern.exec(asset.name)?.[1]).find((value) => value !== undefined);
  if (build === undefined) {
    throw new Error(`release ${tag} of ${repo} has no asset matching ${assetTemplate}`);
  }
  setBinding("build", build);
  template = template.replaceAll("${build}", build);
}

const response = await fetch(template);
if (!response.ok) {
  throw new Error(`${template} returned HTTP ${response.status}`);
}
const sha256 = createHash("sha256")
  .update(Buffer.from(await response.arrayBuffer()))
  .digest("hex");
setBinding(`${kind}Sha256`, sha256);
await writeFile(file, source);
