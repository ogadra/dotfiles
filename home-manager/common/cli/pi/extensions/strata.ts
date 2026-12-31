import { spawn } from "node:child_process";
import type {
  BeforeAgentStartEvent,
  BeforeAgentStartEventResult,
  ExtensionAPI,
  ExtensionContext,
  ExtensionHandler,
  ModelSelectEvent,
} from "@earendil-works/pi-coding-agent";

const script = "@ensureStrata@";
const strataProvider = "@provider@";

let ensuring: Promise<void> | undefined;

const startStrata = (ctx: ExtensionContext): Promise<void> => {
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
};

const maybeEnsure = async (
  provider: string | undefined,
  ctx: ExtensionContext,
): Promise<void> => {
  if (provider === strataProvider) await startStrata(ctx);
};

const onModelSelect: ExtensionHandler<ModelSelectEvent> = async (event, ctx) => {
  await maybeEnsure(event.model.provider, ctx);
};

const onBeforeAgentStart: ExtensionHandler<
  BeforeAgentStartEvent,
  BeforeAgentStartEventResult
> = async (_event, ctx) => {
  await maybeEnsure(ctx.model?.provider, ctx);
};

const strataExtension = (pi: ExtensionAPI) => {
  pi.on("model_select", onModelSelect);
  pi.on("before_agent_start", onBeforeAgentStart);
};

export default strataExtension;
