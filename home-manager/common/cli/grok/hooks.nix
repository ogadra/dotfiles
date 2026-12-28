{
  pkgs,
  inputs,
  isucon ? false,
}:
let
  shared = ../../modules/llm-agent;
in
{
  # Bash/Write/Edit are Claude names; Grok maps them onto run_terminal_command, search_replace, and write.
  hooks = {
    PreToolUse = [
      {
        matcher = "Bash";
        hooks = [
          {
            type = "command";
            command = "bash $HOME/.grok/scripts/pre-bash.sh";
          }
          {
            type = "command";
            command = "bash $HOME/.grok/scripts/rtk-merge.sh";
          }
        ];
      }
    ];
    PostToolUse = [
      {
        matcher = "^(Write|Edit|NotebookEdit)$";
        hooks = [
          {
            type = "command";
            command = "bash $HOME/.grok/scripts/ensure-trailing-newline.sh";
          }
        ];
      }
    ];
    UserPromptSubmit = [
      {
        matcher = "";
        hooks = [
          {
            type = "command";
            command = "bash $HOME/.grok/scripts/herdr-name-tab.sh";
          }
        ];
      }
    ];
    Stop = [
      {
        matcher = "";
        hooks = [
          {
            type = "command";
            command = "bash $HOME/.grok/scripts/herdr-name-tab.sh";
          }
        ];
      }
    ];
  };

  scripts = {
    ".grok/scripts/pre-bash.sh".source = shared + "/scripts/pre-bash.sh";
    ".grok/scripts/normalize.sh".source = shared + "/scripts/normalize.sh";
    ".grok/scripts/send-text.sh".source = shared + "/scripts/send-text.sh";
    ".grok/scripts/rtk-hook.sh".source = shared + "/scripts/rtk-hook.sh";
    ".grok/scripts/rtk-merge.sh".source = ./scripts/rtk-merge.sh;
    ".grok/scripts/statusline.sh".source = ./scripts/statusline.sh;
    ".grok/scripts/herdr-name-tab.sh".source = shared + "/scripts/herdr-name-tab.sh";
    ".grok/scripts/block-herdr-workspace.sh".source = shared + "/scripts/block-herdr-workspace.sh";
    ".grok/scripts/ensure-trailing-newline.sh".source = shared + "/scripts/ensure-trailing-newline.sh";
    ".grok/scripts/git/check.sh".source = shared + "/scripts/git/check.sh";
    ".grok/scripts/git/block-default-commit.sh".source =
      shared + "/scripts/git/block-default-commit.sh";
    ".grok/scripts/git/block-default-push.sh".source = shared + "/scripts/git/block-default-push.sh";
    ".grok/scripts/git/block-force-push.sh".source = shared + "/scripts/git/block-force-push.sh";
    ".grok/scripts/git/block-unreviewed-push.sh".source =
      shared + "/scripts/git/block-unreviewed-push.sh";
    ".grok/scripts/review-stamp.sh".source = shared + "/scripts/review-stamp.sh";
    ".grok/scripts/git/block-rewrite-pushed.sh".source =
      shared + "/scripts/git/block-rewrite-pushed.sh";
    ".grok/scripts/git/block-unsigned-commit.sh".source =
      shared + "/scripts/git/block-unsigned-commit.sh";
    ".grok/scripts/git/block-clone.sh".source = shared + "/scripts/git/block-clone.sh";
    ".grok/scripts/git/block-worktree-outside.sh".source =
      shared + "/scripts/git/block-worktree-outside.sh";
    ".grok/scripts/gh/check.sh".source = shared + "/scripts/gh/check.sh";
    ".grok/scripts/gh/lib.sh".source = shared + "/scripts/gh/lib.sh";
    ".grok/scripts/gh/block-repo-clone.sh".source = shared + "/scripts/gh/block-repo-clone.sh";
    ".grok/scripts/gh/block-pr-close.sh".source = shared + "/scripts/gh/block-pr-close.sh";
    ".grok/scripts/gh/block-reply.sh".source = shared + "/scripts/gh/block-reply.sh";
  }
  // (
    if isucon then
      { }
    else
      {
        ".grok/scripts/block-sudo.sh".source = shared + "/scripts/block-sudo.sh";
        ".grok/scripts/block-non-nix.sh".source = shared + "/scripts/block-non-nix.sh";
        ".grok/scripts/git/block-no-verify.sh".source = shared + "/scripts/git/block-no-verify.sh";
        ".grok/scripts/git/block-merge-non-base.sh".source =
          shared + "/scripts/git/block-merge-non-base.sh";
        ".grok/scripts/git/block-cherry-pick-stacked.sh".source =
          shared + "/scripts/git/block-cherry-pick-stacked.sh";
        ".grok/scripts/git/block-commit-all.sh".source = shared + "/scripts/git/block-commit-all.sh";
        ".grok/scripts/git/block-bulk-add.sh".source = shared + "/scripts/git/block-bulk-add.sh";
        ".grok/scripts/gh/block-pr-body".source = import (shared + "/scripts/gh/block-pr-body.nix") {
          inherit pkgs inputs;
        };
      }
  );
}
