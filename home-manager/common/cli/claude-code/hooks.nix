{
  pkgs,
  inputs,
  isucon ? false,
}:
let
  # executable = true makes home-manager copy the file to set its mode, so the exec bit lives in git and the file stays a symlink to the store
  mkScript = src: { source = src; };
  shared = ../../modules/llm-agent;

  orchestratorGate = {
    type = "command";
    command = "$HOME/.claude/scripts/orchestrator-gate.sh";
  };
in
{
  hooks = {
    Stop = [
      {
        matcher = "";
        hooks = [
          {
            type = "command";
            command = "$HOME/.claude/scripts/herdr-name-tab.sh";
          }
          {
            type = "command";
            command = "$HOME/.claude/scripts/ask-gate.sh";
          }
          {
            type = "command";
            command = "$HOME/.claude/scripts/unverified-gate.sh";
          }
          {
            type = "command";
            command = "$HOME/.claude/scripts/japanese-gate.sh";
          }
        ];
      }
    ];
    UserPromptSubmit = [
      {
        matcher = "";
        hooks = [
          # Hooks are disabled in the summarizer so its own prompt does not re-enter these hooks
          {
            type = "command";
            command = "$HOME/.claude/scripts/herdr-name-tab.sh --model sonnet --no-session-persistence --tools '' --settings '{\"disableAllHooks\":true}'";
          }
          orchestratorGate
        ];
      }
    ];
    SessionEnd = [
      {
        matcher = "";
        hooks = [ orchestratorGate ];
      }
    ];
    PostToolUse = [
      {
        matcher = "^(Write|Edit|NotebookEdit)$";
        hooks = [
          {
            type = "command";
            command = "$HOME/.claude/scripts/ensure-trailing-newline.sh";
          }
        ];
      }
    ];
    PreToolUse = [
      {
        matcher = "Bash";
        hooks = [
          {
            type = "command";
            command = "$HOME/.claude/scripts/pre-bash.sh";
          }
          # Rewriting the command through the rtk proxy compresses its output; pre-bash.sh still judges the original input, so its guards survive this hook
          {
            type = "command";
            command = "$HOME/.claude/scripts/rtk-hook.sh";
          }
        ];
      }
      # A "/" in the name nests the worktree below a direct child of .claude/worktrees
      {
        matcher = "^EnterWorktree$";
        hooks = [
          {
            type = "command";
            command = ''if jq -e '.tool_input.name // "" | contains("/")' >/dev/null; then echo 'Blocked: worktree names must not contain "/".' >&2; exit 2; fi'';
          }
        ];
      }
      # A subagent runs hidden inside this session, while a herdr tab keeps the work visible and steerable from its own pane
      {
        matcher = "^Agent$";
        hooks = [
          {
            type = "command";
            command = "$HOME/.claude/scripts/subagent-gate.sh";
          }
        ];
      }
      {
        matcher = "";
        hooks = [ orchestratorGate ];
      }
    ];
  };

  scripts = {
    ".claude/scripts/pre-bash.sh" = mkScript (shared + "/scripts/pre-bash.sh");
    ".claude/scripts/normalize.sh" = mkScript (shared + "/scripts/normalize.sh");
    ".claude/scripts/send-text.sh" = mkScript (shared + "/scripts/send-text.sh");
    ".claude/scripts/rtk-hook.sh" = mkScript (shared + "/scripts/rtk-hook.sh");
    ".claude/scripts/ensure-trailing-newline.sh" = mkScript (
      shared + "/scripts/ensure-trailing-newline.sh"
    );
    ".claude/scripts/herdr-name-tab.sh" = mkScript (shared + "/scripts/herdr-name-tab.sh");
    ".claude/scripts/ask-gate.sh" = mkScript (shared + "/scripts/ask-gate.sh");
    ".claude/scripts/unverified-gate.sh" = mkScript (shared + "/scripts/unverified-gate.sh");
    ".claude/scripts/japanese-gate.sh" = mkScript (shared + "/scripts/japanese-gate.sh");
    ".claude/scripts/detect-lang".source = pkgs.writers.writePerl "detect-lang" { } (
      builtins.readFile (shared + "/scripts/detect-lang.pl")
    );
    ".claude/scripts/orchestrator-gate.sh" = mkScript (shared + "/scripts/orchestrator-gate.sh");
    ".claude/scripts/orchestrator-lane.sh" = mkScript (shared + "/scripts/orchestrator-lane.sh");
    ".claude/scripts/review-lanes.sh" = mkScript (shared + "/scripts/review-lanes.sh");
    ".claude/scripts/orchestrator-flag.sh" = mkScript (shared + "/scripts/orchestrator-flag.sh");
    ".claude/scripts/subagent-gate.sh" = mkScript (shared + "/scripts/subagent-gate.sh");
    ".claude/scripts/block-herdr-workspace.sh" = mkScript (
      shared + "/scripts/block-herdr-workspace.sh"
    );
    ".claude/scripts/statusline.sh" = mkScript ./scripts/statusline.sh;
    ".claude/scripts/git/check.sh" = mkScript (shared + "/scripts/git/check.sh");
    ".claude/scripts/git/block-default-commit.sh" = mkScript (
      shared + "/scripts/git/block-default-commit.sh"
    );
    ".claude/scripts/git/block-default-push.sh" = mkScript (
      shared + "/scripts/git/block-default-push.sh"
    );
    ".claude/scripts/git/block-force-push.sh" = mkScript (shared + "/scripts/git/block-force-push.sh");
    ".claude/scripts/git/block-rewrite-pushed.sh" = mkScript (
      shared + "/scripts/git/block-rewrite-pushed.sh"
    );
    ".claude/scripts/git/block-unsigned-commit.sh" = mkScript (
      shared + "/scripts/git/block-unsigned-commit.sh"
    );
    ".claude/scripts/git/block-clone.sh" = mkScript (shared + "/scripts/git/block-clone.sh");
    ".claude/scripts/git/block-worktree-outside.sh" = mkScript (
      shared + "/scripts/git/block-worktree-outside.sh"
    );
    ".claude/scripts/gh/check.sh" = mkScript (shared + "/scripts/gh/check.sh");
    ".claude/scripts/gh/lib.sh" = mkScript (shared + "/scripts/gh/lib.sh");
    ".claude/scripts/gh/block-repo-clone.sh" = mkScript (shared + "/scripts/gh/block-repo-clone.sh");
    ".claude/scripts/gh/block-pr-close.sh" = mkScript (shared + "/scripts/gh/block-pr-close.sh");
    ".claude/scripts/gh/block-reply.sh" = mkScript (shared + "/scripts/gh/block-reply.sh");
    ".claude/scripts/gh/block-mention.sh" = mkScript (shared + "/scripts/gh/block-mention.sh");
    ".claude/scripts/gh/pr-body.sh" = mkScript ./scripts/pr-body.sh;
  }
  // (
    if isucon then
      { }
    else
      {
        ".claude/scripts/block-sudo.sh" = mkScript (shared + "/scripts/block-sudo.sh");
        ".claude/scripts/block-non-nix.sh" = mkScript (shared + "/scripts/block-non-nix.sh");
        ".claude/scripts/git/block-no-verify.sh" = mkScript (shared + "/scripts/git/block-no-verify.sh");
        ".claude/scripts/git/block-merge-non-base.sh" = mkScript (
          shared + "/scripts/git/block-merge-non-base.sh"
        );
        ".claude/scripts/git/block-cherry-pick-stacked.sh" = mkScript (
          shared + "/scripts/git/block-cherry-pick-stacked.sh"
        );
        ".claude/scripts/git/block-commit-all.sh" = mkScript (shared + "/scripts/git/block-commit-all.sh");
        ".claude/scripts/git/block-bulk-add.sh" = mkScript (shared + "/scripts/git/block-bulk-add.sh");
        ".claude/scripts/gh/block-pr-body".source = import (shared + "/scripts/gh/block-pr-body.nix") {
          inherit pkgs inputs;
        };
      }
  );
}
