{
  pkgs,
  inputs,
  isucon ? false,
}:
let
  shared = ../../modules/llm-agent;
  # pre-bash.sh loads every guard beside itself, so Pi runs this copy of the tree
  prefix = ".pi/agent/scripts";
in
{
  scripts = {
    "${prefix}/pre-bash.sh".source = shared + "/scripts/pre-bash.sh";
    "${prefix}/normalize.sh".source = shared + "/scripts/normalize.sh";
    "${prefix}/send-text.sh".source = shared + "/scripts/send-text.sh";
    "${prefix}/rtk-hook.sh".source = shared + "/scripts/rtk-hook.sh";
    "${prefix}/ensure-trailing-newline.sh".source = shared + "/scripts/ensure-trailing-newline.sh";
    "${prefix}/herdr-name-tab.sh".source = shared + "/scripts/herdr-name-tab.sh";
    "${prefix}/ask-gate.sh".source = shared + "/scripts/ask-gate.sh";
    "${prefix}/unverified-gate.sh".source = shared + "/scripts/unverified-gate.sh";
    "${prefix}/japanese-gate.sh".source = shared + "/scripts/japanese-gate.sh";
    "${prefix}/detect-lang".source = pkgs.writers.writePerl "detect-lang" { } (
      builtins.readFile (shared + "/scripts/detect-lang.pl")
    );
    "${prefix}/orchestrator-gate.sh".source = shared + "/scripts/orchestrator-gate.sh";
    "${prefix}/orchestrator-lane.sh".source = shared + "/scripts/orchestrator-lane.sh";
    "${prefix}/orchestrator-close.sh".source = shared + "/scripts/orchestrator-close.sh";
    "${prefix}/review-lanes.sh".source = shared + "/scripts/review-lanes.sh";
    "${prefix}/orchestrator-flag.sh".source = shared + "/scripts/orchestrator-flag.sh";
    "${prefix}/subagent-gate.sh".source = shared + "/scripts/subagent-gate.sh";
    "${prefix}/block-herdr-workspace.sh".source = shared + "/scripts/block-herdr-workspace.sh";
    "${prefix}/git/check.sh".source = shared + "/scripts/git/check.sh";
    "${prefix}/git/block-default-commit.sh".source = shared + "/scripts/git/block-default-commit.sh";
    "${prefix}/git/block-default-push.sh".source = shared + "/scripts/git/block-default-push.sh";
    "${prefix}/git/block-force-push.sh".source = shared + "/scripts/git/block-force-push.sh";
    "${prefix}/git/block-rewrite-pushed.sh".source = shared + "/scripts/git/block-rewrite-pushed.sh";
    "${prefix}/git/block-unsigned-commit.sh".source = shared + "/scripts/git/block-unsigned-commit.sh";
    "${prefix}/git/block-clone.sh".source = shared + "/scripts/git/block-clone.sh";
    "${prefix}/git/block-worktree-outside.sh".source =
      shared + "/scripts/git/block-worktree-outside.sh";
    "${prefix}/gh/check.sh".source = shared + "/scripts/gh/check.sh";
    "${prefix}/gh/lib.sh".source = shared + "/scripts/gh/lib.sh";
    "${prefix}/gh/block-repo-clone.sh".source = shared + "/scripts/gh/block-repo-clone.sh";
    "${prefix}/gh/block-pr-close.sh".source = shared + "/scripts/gh/block-pr-close.sh";
    "${prefix}/gh/block-reply.sh".source = shared + "/scripts/gh/block-reply.sh";
    "${prefix}/gh/block-mention.sh".source = shared + "/scripts/gh/block-mention.sh";
  }
  // (
    if isucon then
      { }
    else
      {
        "${prefix}/block-sudo.sh".source = shared + "/scripts/block-sudo.sh";
        "${prefix}/block-non-nix.sh".source = shared + "/scripts/block-non-nix.sh";
        "${prefix}/git/block-no-verify.sh".source = shared + "/scripts/git/block-no-verify.sh";
        "${prefix}/git/block-merge-non-base.sh".source = shared + "/scripts/git/block-merge-non-base.sh";
        "${prefix}/git/block-cherry-pick-stacked.sh".source =
          shared + "/scripts/git/block-cherry-pick-stacked.sh";
        "${prefix}/git/block-commit-all.sh".source = shared + "/scripts/git/block-commit-all.sh";
        "${prefix}/git/block-bulk-add.sh".source = shared + "/scripts/git/block-bulk-add.sh";
        "${prefix}/gh/block-pr-body".source = import (shared + "/scripts/gh/block-pr-body.nix") {
          inherit pkgs inputs;
        };
      }
  );
}
