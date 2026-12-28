{
  pkgs,
  inputs,
  isucon ? false,
}:
let
  shared = ../../modules/llm-agent;
in
{
  # Devin reads Claude Code's hook schema, so event names and the command type carry over unchanged
  hooks = {
    PreToolUse = [
      {
        # Devin's shell tool is lowercase "exec", so Claude's "Bash" matcher never fires here
        matcher = "^exec$";
        hooks = [
          {
            type = "command";
            command = "bash $HOME/.config/devin/scripts/pre-bash.sh";
          }
          {
            type = "command";
            command = "bash $HOME/.config/devin/scripts/rtk-hook.sh";
          }
        ];
      }
    ];
    PostToolUse = [
      {
        matcher = "^(edit|write|notebook_edit)$";
        hooks = [
          {
            type = "command";
            command = "bash $HOME/.config/devin/scripts/ensure-trailing-newline.sh";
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
            command = "bash $HOME/.config/devin/scripts/herdr-name-tab.sh --model swe-2";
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
            command = "bash $HOME/.config/devin/scripts/herdr-name-tab.sh";
          }
        ];
      }
    ];
  };

  scripts = {
    ".config/devin/scripts/pre-bash.sh".source = shared + "/scripts/pre-bash.sh";
    ".config/devin/scripts/normalize.sh".source = shared + "/scripts/normalize.sh";
    ".config/devin/scripts/send-text.sh".source = shared + "/scripts/send-text.sh";
    ".config/devin/scripts/rtk-hook.sh".source = shared + "/scripts/rtk-hook.sh";
    ".config/devin/scripts/herdr-name-tab.sh".source = shared + "/scripts/herdr-name-tab.sh";
    ".config/devin/scripts/block-herdr-workspace.sh".source =
      shared + "/scripts/block-herdr-workspace.sh";
    ".config/devin/scripts/ensure-trailing-newline.sh".source =
      shared + "/scripts/ensure-trailing-newline.sh";
    ".config/devin/scripts/git/check.sh".source = shared + "/scripts/git/check.sh";
    ".config/devin/scripts/git/block-default-commit.sh".source =
      shared + "/scripts/git/block-default-commit.sh";
    ".config/devin/scripts/git/block-default-push.sh".source =
      shared + "/scripts/git/block-default-push.sh";
    ".config/devin/scripts/git/block-force-push.sh".source =
      shared + "/scripts/git/block-force-push.sh";
    ".config/devin/scripts/git/block-unreviewed-push.sh".source =
      shared + "/scripts/git/block-unreviewed-push.sh";
    ".config/devin/scripts/review-stamp.sh".source = shared + "/scripts/review-stamp.sh";
    ".config/devin/scripts/git/block-rewrite-pushed.sh".source =
      shared + "/scripts/git/block-rewrite-pushed.sh";
    ".config/devin/scripts/git/block-unsigned-commit.sh".source =
      shared + "/scripts/git/block-unsigned-commit.sh";
    ".config/devin/scripts/git/block-clone.sh".source = shared + "/scripts/git/block-clone.sh";
    ".config/devin/scripts/git/block-worktree-outside.sh".source =
      shared + "/scripts/git/block-worktree-outside.sh";
    ".config/devin/scripts/gh/check.sh".source = shared + "/scripts/gh/check.sh";
    ".config/devin/scripts/gh/lib.sh".source = shared + "/scripts/gh/lib.sh";
    ".config/devin/scripts/gh/block-repo-clone.sh".source = shared + "/scripts/gh/block-repo-clone.sh";
    ".config/devin/scripts/gh/block-pr-close.sh".source = shared + "/scripts/gh/block-pr-close.sh";
    ".config/devin/scripts/gh/block-reply.sh".source = shared + "/scripts/gh/block-reply.sh";
  }
  // (
    if isucon then
      { }
    else
      {
        ".config/devin/scripts/block-sudo.sh".source = shared + "/scripts/block-sudo.sh";
        ".config/devin/scripts/block-non-nix.sh".source = shared + "/scripts/block-non-nix.sh";
        ".config/devin/scripts/git/block-no-verify.sh".source = shared + "/scripts/git/block-no-verify.sh";
        ".config/devin/scripts/git/block-merge-non-base.sh".source =
          shared + "/scripts/git/block-merge-non-base.sh";
        ".config/devin/scripts/git/block-cherry-pick-stacked.sh".source =
          shared + "/scripts/git/block-cherry-pick-stacked.sh";
        ".config/devin/scripts/git/block-commit-all.sh".source =
          shared + "/scripts/git/block-commit-all.sh";
        ".config/devin/scripts/git/block-bulk-add.sh".source = shared + "/scripts/git/block-bulk-add.sh";
        ".config/devin/scripts/gh/block-pr-body".source =
          import (shared + "/scripts/gh/block-pr-body.nix")
            {
              inherit pkgs inputs;
            };
      }
  );
}
