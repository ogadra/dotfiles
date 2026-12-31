import { createHash } from "node:crypto";
import { readFile, writeFile } from "node:fs/promises";

interface File {
  url: string;
  sha256: string;
}

interface Manifest {
  version: string;
  platforms: Record<string, Record<string, File>>;
}

const manifestUrl = new URL("./manifest.json", import.meta.url);
const { version }: Manifest = JSON.parse(await readFile(manifestUrl, "utf8"));

const assetNames: Record<string, Record<string, string>> = {
  "aarch64-darwin": { app: "asyar_arm64.app.tar.gz" },
  "x86_64-linux": { app: `asyar_${version}_amd64.AppImage`, summon: "asyar-summon_amd64" },
};

const sha256 = async (url: string): Promise<string> => {
  const response = await fetch(url);
  if (!response.ok) {
    throw new Error(`${url} returned HTTP ${response.status}`);
  }
  return createHash("sha256")
    .update(Buffer.from(await response.arrayBuffer()))
    .digest("hex");
};

const platforms: Manifest["platforms"] = {};
for (const [system, roles] of Object.entries(assetNames)) {
  platforms[system] = {};
  for (const [role, name] of Object.entries(roles)) {
    const url = `https://github.com/Xoshbin/asyar/releases/download/v${version}/${name}`;
    platforms[system][role] = { url, sha256: await sha256(url) };
  }
}

const manifest: Manifest = { version, platforms };
await writeFile(manifestUrl, `${JSON.stringify(manifest, null, 2)}\n`);
