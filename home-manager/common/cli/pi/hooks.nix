{
  pkgs,
  inputs,
  isucon ? false,
  scriptsPrefix,
}:
let
  shared = ../../modules/llm-agent;
in
{
  scripts = {
    "${scriptsPrefix}/pre-bash.sh".source = shared + "/scripts/pre-bash.sh";
    "${scriptsPrefix}/normalize.sh".source = shared + "/scripts/normalize.sh";
    "${scriptsPrefix}/send-text.sh".source = shared + "/scripts/send-text.sh";
    "${scriptsPrefix}/rtk-hook.sh".source = shared + "/scripts/rtk-hook.sh";
    "${scriptsPrefix}/ensure-trailing-newline.sh".source =
      shared + "/scripts/ensure-trailing-newline.sh";
    "${scriptsPrefix}/herdr-name-tab.sh".source = shared + "/scripts/herdr-name-tab.sh";
    "${scriptsPrefix}/ask-gate.sh".source = shared + "/scripts/ask-gate.sh";
    "${scriptsPrefix}/unverified-gate.sh".source = shared + "/scripts/unverified-gate.sh";
    "${scriptsPrefix}/japanese-gate.sh".source = shared + "/scripts/japanese-gate.sh";
    "${scriptsPrefix}/detect-lang".source = pkgs.writers.writePerl "detect-lang" { } (
      builtins.readFile (shared + "/scripts/detect-lang.pl")
    );
    "${scriptsPrefix}/orchestrator-gate.sh".source = shared + "/scripts/orchestrator-gate.sh";
    "${scriptsPrefix}/orchestrator-lane.sh".source = shared + "/scripts/orchestrator-lane.sh";
    "${scriptsPrefix}/orchestrator-close.sh".source = shared + "/scripts/orchestrator-close.sh";
    "${scriptsPrefix}/review-lanes.sh".source = shared + "/scripts/review-lanes.sh";
    "${scriptsPrefix}/orchestrator-flag.sh".source = shared + "/scripts/orchestrator-flag.sh";
    "${scriptsPrefix}/subagent-gate.sh".source = shared + "/scripts/subagent-gate.sh";
    "${scriptsPrefix}/block-herdr-workspace.sh".source = shared + "/scripts/block-herdr-workspace.sh";
    "${scriptsPrefix}/git/check.sh".source = shared + "/scripts/git/check.sh";
    "${scriptsPrefix}/git/block-default-commit.sh".source =
      shared + "/scripts/git/block-default-commit.sh";
    "${scriptsPrefix}/git/block-default-push.sh".source = shared + "/scripts/git/block-default-push.sh";
    "${scriptsPrefix}/git/block-force-push.sh".source = shared + "/scripts/git/block-force-push.sh";
    "${scriptsPrefix}/git/block-rewrite-pushed.sh".source =
      shared + "/scripts/git/block-rewrite-pushed.sh";
    "${scriptsPrefix}/git/block-unsigned-commit.sh".source =
      shared + "/scripts/git/block-unsigned-commit.sh";
    "${scriptsPrefix}/git/block-clone.sh".source = shared + "/scripts/git/block-clone.sh";
    "${scriptsPrefix}/git/block-worktree-outside.sh".source =
      shared + "/scripts/git/block-worktree-outside.sh";
    "${scriptsPrefix}/gh/check.sh".source = shared + "/scripts/gh/check.sh";
    "${scriptsPrefix}/gh/lib.sh".source = shared + "/scripts/gh/lib.sh";
    "${scriptsPrefix}/gh/block-repo-clone.sh".source = shared + "/scripts/gh/block-repo-clone.sh";
    "${scriptsPrefix}/gh/block-pr-close.sh".source = shared + "/scripts/gh/block-pr-close.sh";
    "${scriptsPrefix}/gh/block-reply.sh".source = shared + "/scripts/gh/block-reply.sh";
    "${scriptsPrefix}/gh/block-mention.sh".source = shared + "/scripts/gh/block-mention.sh";
  }
  // (
    if isucon then
      { }
    else
      {
        "${scriptsPrefix}/block-sudo.sh".source = shared + "/scripts/block-sudo.sh";
        "${scriptsPrefix}/block-non-nix.sh".source = shared + "/scripts/block-non-nix.sh";
        "${scriptsPrefix}/git/block-no-verify.sh".source = shared + "/scripts/git/block-no-verify.sh";
        "${scriptsPrefix}/git/block-merge-non-base.sh".source =
          shared + "/scripts/git/block-merge-non-base.sh";
        "${scriptsPrefix}/git/block-cherry-pick-stacked.sh".source =
          shared + "/scripts/git/block-cherry-pick-stacked.sh";
        "${scriptsPrefix}/git/block-commit-all.sh".source = shared + "/scripts/git/block-commit-all.sh";
        "${scriptsPrefix}/git/block-bulk-add.sh".source = shared + "/scripts/git/block-bulk-add.sh";
        "${scriptsPrefix}/gh/block-pr-body".source = import (shared + "/scripts/gh/block-pr-body.nix") {
          inherit pkgs inputs;
        };
      }
  );
}
