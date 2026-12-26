{ config, pkgs, ... }:
let
  fill = import ../../../../lib/fill.nix;
in
{
  programs.zsh = {
    enable = true;

    # Secrets and machine-local variables live outside the repository.
    envExtra =
      builtins.readFile ./envExtra.zsh
      # agent() must live in .zshenv so `zsh -c` callers (which skip .zshrc) see it.
      + builtins.readFile ./agent.zsh;

    initContent =
      fill ./initContent.zsh
        [ "@gomi@" "@clipboard@" "@fzf@" "@gnused@" "@fish@" ]
        [
          (pkgs.gomi)
          (if pkgs.stdenv.hostPlatform.isLinux then "wl-copy" else "pbcopy")
          (config.programs.fzf.package)
          (pkgs.gnused)
          (pkgs.fish)
        ];
  };
}
