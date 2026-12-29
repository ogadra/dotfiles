import { spawn } from "node:child_process";
import { homedir } from "node:os";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

const script = `${homedir()}/.pi/agent/scripts/ensure-strata.sh`;

let ensuring: Promise<void> | undefined;

function ensureStrata(ctx: ExtensionContext): Promise<void> {
  ensuring ??= new Promise<void>((resolve, reject) => {
    ctx.ui.notify("Starting local Strata server…", "info");
    const child = spawn("bash", [script], { stdio: ["ignore", "ignore", "pipe"] });
    let stderr = "";
    child.stderr.on("data", (chunk) => {
      stderr += chunk;
    });
    child.on("error", reject);
    child.on("close", (code) => {
      if (code === 0) {
        ctx.ui.notify("Strata is ready", "info");
        resolve();
      } else {
        reject(new Error(stderr.trim() || `ensure-strata exited ${code}`));
      }
    });
  }).finally(() => {
    ensuring = undefined;
  });
  return ensuring;
}

async function maybeEnsure(
  provider: string | undefined,
  ctx: ExtensionContext,
): Promise<void> {
  if (provider === "strata") await ensureStrata(ctx);
}

export default function (pi: ExtensionAPI) {
  pi.on("model_select", async (event, ctx) => {
    await maybeEnsure(event.model.provider, ctx);
  });
  pi.on("before_agent_start", async (_event, ctx) => {
    await maybeEnsure(ctx.model?.provider, ctx);
  });
}
