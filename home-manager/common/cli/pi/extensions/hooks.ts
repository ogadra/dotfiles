import { spawnSync } from "node:child_process";
import { homedir } from "node:os";
import type {
  BeforeAgentStartEvent,
  BeforeAgentStartEventResult,
  ExtensionAPI,
  ExtensionContext,
  ExtensionHandler,
  SessionShutdownEvent,
  ToolCallEvent,
  ToolCallEventResult,
  ToolResultEvent,
  ToolResultEventResult,
  TurnEndEvent,
  TurnEndEventResult,
} from "@earendil-works/pi-coding-agent";

const scripts = `${homedir()}/@scriptsPrefix@`;

type HookResult = { status: number; stderr: string; stdout: string };

const sessionId = (ctx: ExtensionContext): string => {
  const id = ctx.sessionManager.getSessionId();
  if (typeof id !== "string" || id.length === 0) {
    throw new Error("Pi session has no session id");
  }
  return id;
};

const hookEnv = (attended: boolean) => {
  const env = { ...process.env };
  if (attended) {
    env.CLAUDE_CODE_SESSION_ATTENDED = "1";
  } else {
    delete env.CLAUDE_CODE_SESSION_ATTENDED;
  }
  return env;
};

const run = (script: string, payload: unknown, attended: boolean): HookResult => {
  const result = spawnSync("bash", [`${scripts}/${script}`], {
    input: JSON.stringify(payload),
    encoding: "utf8",
    env: hookEnv(attended),
  });
  const stderr = typeof result.stderr === "string" ? result.stderr : "";
  const stdout = typeof result.stdout === "string" ? result.stdout : "";
  if (result.error) {
    return { status: 1, stderr: result.error.message, stdout };
  }
  if (result.status === null) {
    return { status: 1, stderr, stdout };
  }
  return { status: result.status, stderr, stdout };
};

const reasonText = (result: HookResult, script: string): string => {
  const stderr = result.stderr.trim();
  if (stderr.length > 0) return stderr;
  const stdout = result.stdout.trim();
  if (stdout.length > 0) return stdout;
  return `${script} exited ${result.status}`;
};

const block = (result: HookResult, script: string): { block: true; reason: string } | undefined => {
  if (result.status === 0) return undefined;
  return { block: true, reason: reasonText(result, script) };
};

const commandOf = (input: Record<string, unknown>): string => {
  const command = input.command;
  if (typeof command !== "string") {
    throw new Error("shell tool call has no command");
  }
  return command;
};

const pathOf = (input: Record<string, unknown>): string | undefined => {
  const path = input.path;
  if (typeof path !== "string" || path.length === 0) return undefined;
  return path;
};

const invokedOrchestrator = (prompt: string): boolean => {
  if (/^\s*\/skill:orchestrator(\s|$)/.test(prompt)) return true;
  if (/^\s*\/orchestrator(\s|$)/.test(prompt)) return true;
  return prompt.includes('<skill name="orchestrator"');
};

const assistantText = (message: { role?: unknown; content?: unknown }): string | undefined => {
  if (message.role !== "assistant" || !Array.isArray(message.content)) return undefined;
  const parts: string[] = [];
  for (const part of message.content) {
    if (typeof part !== "object" || part === null) continue;
    if (!("type" in part) || !("text" in part)) continue;
    if (part.type === "text" && typeof part.text === "string") parts.push(part.text);
  }
  if (parts.length === 0) return undefined;
  return parts.join("");
};

const rewrittenCommand = (stdout: string): string | undefined => {
  const text = stdout.trim();
  if (text.length === 0) return undefined;
  let parsed: unknown;
  try {
    parsed = JSON.parse(text);
  } catch (error) {
    throw new Error("rtk hook returned non-JSON output", { cause: error });
  }
  if (typeof parsed !== "object" || parsed === null) {
    throw new Error("rtk hook returned non-object JSON");
  }
  if (!("hookSpecificOutput" in parsed)) return undefined;
  const hookSpecificOutput = parsed.hookSpecificOutput;
  if (hookSpecificOutput === undefined) return undefined;
  if (typeof hookSpecificOutput !== "object" || hookSpecificOutput === null) {
    throw new Error("rtk hookSpecificOutput is not an object");
  }
  if (!("updatedInput" in hookSpecificOutput)) return undefined;
  const updatedInput = hookSpecificOutput.updatedInput;
  if (updatedInput === undefined) return undefined;
  if (typeof updatedInput !== "object" || updatedInput === null) {
    throw new Error("rtk updatedInput is not an object");
  }
  if (!("command" in updatedInput)) return undefined;
  const command = updatedInput.command;
  if (command === undefined) return undefined;
  if (typeof command !== "string") {
    throw new Error("rtk updated command is not a string");
  }
  return command;
};

// Pi loads a skill by reading its SKILL.md, and the gate sets the flag only on a Skill call
const gateToolName = (toolName: string, path: string | undefined): string => {
  if (toolName === "read" && path !== undefined && path.endsWith("/orchestrator/SKILL.md")) {
    return "Skill";
  }
  switch (toolName) {
    case "bash":
    case "powershell":
      return "Bash";
    case "write":
      return "Write";
    case "edit":
      return "Edit";
    case "read":
      return "Read";
    case "grep":
      return "Grep";
    case "find":
      return "Glob";
    default:
      return toolName;
  }
};

const llmAgentHooks = (pi: ExtensionAPI) => {
  let stopHookActive = false;

  const onToolCall: ExtensionHandler<ToolCallEvent, ToolCallEventResult> = (event, ctx) => {
    const attended = ctx.hasUI;
    const sid = sessionId(ctx);
    const input: Record<string, unknown> = event.input;
    if (event.toolName === "agent" || event.toolName === "subagent") {
      const denied = block(
        run(
          "subagent-gate.sh",
          {
            hook_event_name: "PreToolUse",
            session_id: sid,
            cwd: ctx.cwd,
            tool_name: event.toolName,
            tool_input: input,
          },
          attended,
        ),
        "subagent-gate.sh",
      );
      if (denied) return denied;
    }
    if (event.toolName === "bash" || event.toolName === "powershell") {
      const payload = {
        hook_event_name: "PreToolUse",
        session_id: sid,
        cwd: ctx.cwd,
        tool_name: "Bash",
        tool_input: { command: commandOf(input) },
      };
      const pre = block(run("pre-bash.sh", payload, attended), "pre-bash.sh");
      if (pre) return pre;
      const orch = block(run("orchestrator-gate.sh", payload, attended), "orchestrator-gate.sh");
      if (orch) return orch;
      const rtk = run("rtk-hook.sh", payload, attended);
      const rtkBlock = block(rtk, "rtk-hook.sh");
      if (rtkBlock) return rtkBlock;
      const next = rewrittenCommand(rtk.stdout);
      if (next !== undefined) input.command = next;
      return;
    }
    const path = pathOf(input);
    const toolName = gateToolName(event.toolName, path);
    const toolInput: Record<string, unknown> = {};
    if (path !== undefined) toolInput.file_path = path;
    if (toolName === "Skill") toolInput.skill = "orchestrator";
    return block(
      run(
        "orchestrator-gate.sh",
        {
          hook_event_name: "PreToolUse",
          session_id: sid,
          cwd: ctx.cwd,
          tool_name: toolName,
          tool_input: toolInput,
        },
        attended,
      ),
      "orchestrator-gate.sh",
    );
  };


  const onToolResult: ExtensionHandler<ToolResultEvent, ToolResultEventResult> = (event, ctx) => {
    if (event.isError) return;
    if (event.toolName !== "write" && event.toolName !== "edit") return;
    const path = pathOf(event.input);
    if (path === undefined) return;
    run(
      "ensure-trailing-newline.sh",
      {
        hook_event_name: "PostToolUse",
        cwd: ctx.cwd,
        tool_input: { file_path: path },
      },
      ctx.hasUI,
    );
  };


  const onBeforeAgentStart: ExtensionHandler<BeforeAgentStartEvent, BeforeAgentStartEventResult> = (event, ctx) => {
    if (event.messageType !== "user") return;
    stopHookActive = false;
    const payload = {
      hook_event_name: "UserPromptSubmit",
      session_id: sessionId(ctx),
      cwd: ctx.cwd,
      prompt: event.prompt,
    };
    run("herdr-name-tab.sh", payload, ctx.hasUI);
    run("orchestrator-gate.sh", payload, ctx.hasUI);
    // Pi expands /skill:orchestrator before this event, and the gate arms only on a Skill call or a /orchestrator prompt
    if (!invokedOrchestrator(event.prompt)) return;
    run(
      "orchestrator-gate.sh",
      {
        hook_event_name: "PreToolUse",
        session_id: payload.session_id,
        cwd: ctx.cwd,
        tool_name: "Skill",
        tool_input: { skill: "orchestrator" },
      },
      ctx.hasUI,
    );
  };


  const onTurnEnd: ExtensionHandler<TurnEndEvent, TurnEndEventResult> = (event, ctx) => {
    if (event.outcome !== "completed" || event.toolResults.length > 0) return;
    const text = assistantText(event.message);
    if (text === undefined) return;
    const payload = {
      hook_event_name: "Stop",
      session_id: sessionId(ctx),
      cwd: ctx.cwd,
      last_assistant_message: text,
      stop_hook_active: stopHookActive,
    };
    run("herdr-name-tab.sh", payload, ctx.hasUI);
    for (const script of ["ask-gate.sh", "unverified-gate.sh", "japanese-gate.sh"]) {
      const result = run(script, payload, ctx.hasUI);
      if (result.status === 0) continue;
      if (stopHookActive) {
        stopHookActive = false;
        return;
      }
      stopHookActive = true;
      const content = reasonText(result, script);
      return {
        entries: [
          ...event.entries,
          { type: "custom_message" as const, customType: "llm-agent-hook", content, display: false },
        ],
        continue: true,
      };
    }
    stopHookActive = false;
  };


  const onSessionShutdown: ExtensionHandler<SessionShutdownEvent> = (_event, ctx) => {
    stopHookActive = false;
    run(
      "orchestrator-gate.sh",
      {
        hook_event_name: "SessionEnd",
        session_id: sessionId(ctx),
        cwd: ctx.cwd,
      },
      ctx.hasUI,
    );
  };

  pi.on("tool_call", onToolCall);
  pi.on("tool_result", onToolResult);
  pi.on("before_agent_start", onBeforeAgentStart);
  pi.on("turn_end", onTurnEnd);
  pi.on("session_shutdown", onSessionShutdown);
};

export default llmAgentHooks;
