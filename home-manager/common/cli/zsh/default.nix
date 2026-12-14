{ config, pkgs, ... }:
{
  programs.zsh = {
    enable = true;

    # Secrets and machine-local variables live outside the repository.
    envExtra =
      builtins.readFile ./envExtra.zsh
      # agent() must live in .zshenv so `zsh -c` callers (which skip .zshrc) see it.
      + builtins.readFile ./agent.zsh;

    initContent = builtins.replaceStrings [ "@gomi@" "@clipboard@" "@fzf@" "@gnused@" "@fish@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (pkgs.gomi)
        (if pkgs.stdenv.hostPlatform.isLinux then "wl-copy" else "pbcopy")
        (config.programs.fzf.package)
        (pkgs.gnused)
        (pkgs.fish)
      ]
    ) (builtins.readFile ./initContent.zsh);
  };
}
