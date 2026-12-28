{
  pkgs,
  inputs,
  isucon ? false,
}:
let
  shared = ../../modules/llm-agent;

  orchestratorGate = {
    type = "command";
    command = "bash $HOME/.claude/scripts/orchestrator-gate.sh";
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
            command = "bash $HOME/.claude/scripts/herdr-name-tab.sh";
          }
          {
            type = "command";
            command = "bash $HOME/.claude/scripts/ask-gate.sh";
          }
          {
            type = "command";
            command = "bash $HOME/.claude/scripts/unverified-gate.sh";
          }
          {
            type = "command";
            command = "bash $HOME/.claude/scripts/japanese-gate.sh";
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
            command = "bash $HOME/.claude/scripts/herdr-name-tab.sh --model sonnet --no-session-persistence --tools '' --settings '{\"disableAllHooks\":true}'";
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
            command = "bash $HOME/.claude/scripts/ensure-trailing-newline.sh";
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
            command = "bash $HOME/.claude/scripts/pre-bash.sh";
          }
          # Rewriting the command through the rtk proxy compresses its output; pre-bash.sh still judges the original input, so its guards survive this hook
          {
            type = "command";
            command = "bash $HOME/.claude/scripts/rtk-hook.sh";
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
            command = "bash $HOME/.claude/scripts/subagent-gate.sh";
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
    ".claude/scripts/pre-bash.sh".source = shared + "/scripts/pre-bash.sh";
    ".claude/scripts/normalize.sh".source = shared + "/scripts/normalize.sh";
    ".claude/scripts/send-text.sh".source = shared + "/scripts/send-text.sh";
    ".claude/scripts/rtk-hook.sh".source = shared + "/scripts/rtk-hook.sh";
    ".claude/scripts/ensure-trailing-newline.sh".source =
      shared + "/scripts/ensure-trailing-newline.sh";
    ".claude/scripts/herdr-name-tab.sh".source = shared + "/scripts/herdr-name-tab.sh";
    ".claude/scripts/ask-gate.sh".source = shared + "/scripts/ask-gate.sh";
    ".claude/scripts/unverified-gate.sh".source = shared + "/scripts/unverified-gate.sh";
    ".claude/scripts/japanese-gate.sh".source = shared + "/scripts/japanese-gate.sh";
    ".claude/scripts/detect-lang".source = pkgs.writers.writePerl "detect-lang" { } (
      builtins.readFile (shared + "/scripts/detect-lang.pl")
    );
    ".claude/scripts/orchestrator-gate.sh".source = shared + "/scripts/orchestrator-gate.sh";
    ".claude/scripts/orchestrator-lane.sh".source = shared + "/scripts/orchestrator-lane.sh";
    ".claude/scripts/orchestrator-close.sh".source = shared + "/scripts/orchestrator-close.sh";
    ".claude/scripts/review-lanes.sh".source = shared + "/scripts/review-lanes.sh";
    ".claude/scripts/review-stamp.sh".source = shared + "/scripts/review-stamp.sh";
    ".claude/scripts/orchestrator-flag.sh".source = shared + "/scripts/orchestrator-flag.sh";
    ".claude/scripts/subagent-gate.sh".source = shared + "/scripts/subagent-gate.sh";
    ".claude/scripts/block-herdr-workspace.sh".source = shared + "/scripts/block-herdr-workspace.sh";
    ".claude/scripts/statusline.sh".source = ./scripts/statusline.sh;
    ".claude/scripts/git/check.sh".source = shared + "/scripts/git/check.sh";
    ".claude/scripts/git/block-default-commit.sh".source =
      shared + "/scripts/git/block-default-commit.sh";
    ".claude/scripts/git/block-default-push.sh".source = shared + "/scripts/git/block-default-push.sh";
    ".claude/scripts/git/block-force-push.sh".source = shared + "/scripts/git/block-force-push.sh";
    ".claude/scripts/git/block-unreviewed-push.sh".source =
      shared + "/scripts/git/block-unreviewed-push.sh";
    ".claude/scripts/git/block-rewrite-pushed.sh".source =
      shared + "/scripts/git/block-rewrite-pushed.sh";
    ".claude/scripts/git/block-unsigned-commit.sh".source =
      shared + "/scripts/git/block-unsigned-commit.sh";
    ".claude/scripts/git/block-clone.sh".source = shared + "/scripts/git/block-clone.sh";
    ".claude/scripts/git/block-worktree-outside.sh".source =
      shared + "/scripts/git/block-worktree-outside.sh";
    ".claude/scripts/gh/check.sh".source = shared + "/scripts/gh/check.sh";
    ".claude/scripts/gh/lib.sh".source = shared + "/scripts/gh/lib.sh";
    ".claude/scripts/gh/block-repo-clone.sh".source = shared + "/scripts/gh/block-repo-clone.sh";
    ".claude/scripts/gh/block-pr-close.sh".source = shared + "/scripts/gh/block-pr-close.sh";
    ".claude/scripts/gh/block-reply.sh".source = shared + "/scripts/gh/block-reply.sh";
    ".claude/scripts/gh/block-mention.sh".source = shared + "/scripts/gh/block-mention.sh";
    ".claude/scripts/gh/pr-body.sh".source = ./scripts/pr-body.sh;
  }
  // (
    if isucon then
      { }
    else
      {
        ".claude/scripts/block-sudo.sh".source = shared + "/scripts/block-sudo.sh";
        ".claude/scripts/block-non-nix.sh".source = shared + "/scripts/block-non-nix.sh";
        ".claude/scripts/git/block-no-verify.sh".source = shared + "/scripts/git/block-no-verify.sh";
        ".claude/scripts/git/block-merge-non-base.sh".source =
          shared + "/scripts/git/block-merge-non-base.sh";
        ".claude/scripts/git/block-cherry-pick-stacked.sh".source =
          shared + "/scripts/git/block-cherry-pick-stacked.sh";
        ".claude/scripts/git/block-commit-all.sh".source = shared + "/scripts/git/block-commit-all.sh";
        ".claude/scripts/git/block-bulk-add.sh".source = shared + "/scripts/git/block-bulk-add.sh";
        ".claude/scripts/gh/block-pr-body".source = import (shared + "/scripts/gh/block-pr-body.nix") {
          inherit pkgs inputs;
        };
      }
  );
}
