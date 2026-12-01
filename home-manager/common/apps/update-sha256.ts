import { createHash } from "node:crypto";
import { readFile, writeFile } from "node:fs/promises";

interface Asset {
  name: string;
}

interface RaycastRelease {
  builds: { url: string }[];
}

async function fetchJson<T>(url: string): Promise<T> {
  const response = await fetch(url);
  if (!response.ok) {
    throw new Error(`${url} returned HTTP ${response.status}`);
  }
  return (await response.json()) as T;
}

async function candidateUrls(template: string): Promise<string[]> {
  const github = /^(https:\/\/github\.com\/([^/]+\/[^/]+)\/releases\/download\/([^/]+)\/)/.exec(template);
  if (github !== null) {
    const [, prefix, repo, tag] = github;
    const { assets } = await fetchJson<{ assets: Asset[] }>(`https://api.github.com/repos/${repo}/releases/tags/${tag}`);
    return assets.map((asset) => prefix + asset.name);
  }
  if (template.startsWith("https://x-r2.raycast-releases.com/")) {
    const { releases } = await fetchJson<{ releases: RaycastRelease[] }>("https://x.raycast-releases.com/releases");
    return releases.flatMap((release) => release.builds.map((build) => build.url));
  }
  throw new Error(`${file} builds a URL from build on an unsupported host`);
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
  const [before, after] = template.split("${build}").map((part) => part.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"));
  const pattern = new RegExp(`^${before}([^/]+)${after}$`);
  const build = (await candidateUrls(template)).map((url) => pattern.exec(url)?.[1]).find((value) => value !== undefined);
  if (build === undefined) {
    throw new Error(`no release asset matches ${template}`);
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
