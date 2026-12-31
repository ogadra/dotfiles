import { isAbsolute, relative, resolve, sep } from "node:path";
import type {
  ExtensionAPI,
  ExtensionContext,
  ExtensionHandler,
  SessionStartEvent,
} from "@earendil-works/pi-coding-agent";
import { truncateToWidth } from "@earendil-works/pi-tui";

const reset = "\x1b[0m";
const usageColor = "\x1b[33m";
const metaColor = "\x1b[37m";
const modelColor = "\x1b[93m";
const separator = "\x1b[2m · \x1b[0m";
const costShowUsd = 0.005;

type FooterTheme = {
  fg: (name: "dim", text: string) => string;
};

type FooterData = {
  getGitBranch: () => string | null;
  getExtensionStatuses: () => ReadonlyMap<string, string>;
  onBranchChange: (callback: () => void) => () => void;
};

const paint = (color: string, text: string): string => {
  return `${color}${text}${reset}`;
};

const homeDir = (): string | undefined => {
  const home = process.env.HOME;
  if (typeof home === "string" && home.length > 0) return home;
  return undefined;
};

const shortenHome = (cwd: string): string => {
  const home = homeDir();
  if (home === undefined) return cwd;
  const resolvedCwd = resolve(cwd);
  const resolvedHome = resolve(home);
  const relativeToHome = relative(resolvedHome, resolvedCwd);
  const inside =
    relativeToHome === "" ||
    (relativeToHome !== ".." && !relativeToHome.startsWith(`..${sep}`) && !isAbsolute(relativeToHome));
  if (!inside) return cwd;
  return relativeToHome === "" ? "~" : `~${sep}${relativeToHome}`;
};

const location = (ctx: ExtensionContext, footerData: FooterData): string => {
  let pwd = shortenHome(ctx.sessionManager.getCwd());
  const branch = footerData.getGitBranch();
  if (branch !== null && branch.length > 0) pwd = `${pwd} (${branch})`;
  const name = ctx.sessionManager.getSessionName();
  if (typeof name === "string" && name.trim().length > 0) pwd = `${pwd} • ${name.trim()}`;
  return pwd;
};

const costTotal = (usage: unknown): number | undefined => {
  if (typeof usage !== "object" || usage === null || !("cost" in usage)) return undefined;
  const cost = usage.cost;
  if (typeof cost !== "object" || cost === null || !("total" in cost)) return undefined;
  const total = cost.total;
  if (typeof total !== "number" || !Number.isFinite(total)) return undefined;
  return total;
};

const entryCost = (entry: unknown): number | undefined => {
  if (typeof entry !== "object" || entry === null || !("type" in entry)) return undefined;
  const type = entry.type;
  if (type === "usage" || type === "branch_summary" || type === "compaction") {
    return "usage" in entry ? costTotal(entry.usage) : undefined;
  }
  if (type !== "message" || !("message" in entry)) return undefined;
  const message = entry.message;
  if (typeof message !== "object" || message === null || !("role" in message)) return undefined;
  if (message.role === "assistant" || message.role === "toolResult") {
    return "usage" in message ? costTotal(message.usage) : undefined;
  }
  return undefined;
};

const contextText = (ctx: ExtensionContext): string | undefined => {
  const usage = ctx.getContextUsage();
  if (usage === undefined || usage.percent === null || !Number.isFinite(usage.percent)) return undefined;
  return `Context ${Math.round(usage.percent)}% used`;
};

const sessionCostText = (ctx: ExtensionContext): string | undefined => {
  let total = 0;
  let priced = false;
  for (const entry of ctx.sessionManager.getEntries()) {
    const cost = entryCost(entry);
    if (cost === undefined) continue;
    total += cost;
    priced = true;
  }
  if (!priced || total < costShowUsd) return undefined;
  return `$${total.toFixed(2)} session`;
};

const modelText = (ctx: ExtensionContext): string | undefined => {
  const model = ctx.model;
  if (model === undefined || model.id.length === 0) return undefined;
  const level = ctx.thinkingLevel;
  if (model.reasoning !== true || level === undefined || level === "off") return model.id;
  if (` ${model.id} `.includes(` ${level} `)) return model.id;
  return `${model.id} ${level}`;
};

const statusPhrase = (ctx: ExtensionContext): string | undefined => {
  const parts: string[] = [];
  const context = contextText(ctx);
  if (context !== undefined) parts.push(paint(usageColor, context));
  const cost = sessionCostText(ctx);
  if (cost !== undefined) parts.push(paint(metaColor, cost));
  const model = modelText(ctx);
  if (model !== undefined) parts.push(paint(modelColor, model));
  if (parts.length === 0) return undefined;
  let out = "";
  for (const part of parts) {
    out = out.length === 0 ? part : `${out}${separator}${part}`;
  }
  return out;
};

const extensionLine = (statuses: ReadonlyMap<string, string>, width: number): string | undefined => {
  if (statuses.size === 0) return undefined;
  const texts = Array.from(statuses.entries())
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([, text]) => text.replace(/[\r\n\t]/g, " ").replace(/ +/g, " ").trim())
    .filter((text) => text.length > 0);
  if (texts.length === 0) return undefined;
  return truncateToWidth(texts.join(" "), width, "...");
};

const renderFooter = (ctx: ExtensionContext, theme: FooterTheme, footerData: FooterData, width: number): string[] => {
  const lines = [truncateToWidth(theme.fg("dim", location(ctx, footerData)), width, theme.fg("dim", "..."))];
  const phrase = statusPhrase(ctx);
  if (phrase !== undefined) lines.push(truncateToWidth(phrase, width, "..."));
  const extra = extensionLine(footerData.getExtensionStatuses(), width);
  if (extra !== undefined) lines.push(extra);
  return lines;
};

const onSessionStart: ExtensionHandler<SessionStartEvent> = (_event, ctx) => {
  if (ctx.mode !== "tui") return;
  ctx.ui.setFooter((tui, theme, footerData) => {
    const unsub = footerData.onBranchChange(() => tui.requestRender());
    return {
      dispose: unsub,
      invalidate: () => {},
      render: (width: number): string[] => renderFooter(ctx, theme, footerData, width),
    };
  });
};

const statusExtension = (pi: ExtensionAPI) => {
  pi.on("session_start", onSessionStart);
};

export default statusExtension;
