{
  config,
  lib,
  pkgs,
  ...
}:
let
  gitleaksConfig = "${config.xdg.configHome}/gitleaks/gitleaks.toml";
  gitleaksRelPath = "github.com/ogadra/dotfiles/data/gitleaks.toml";
in
{
  home.packages = [ pkgs.gitleaks ];

  home.sessionVariables.GITLEAKS_CONFIG = gitleaksConfig;

  home.activation.gitleaksConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@0@" "@1@" "@2@" "@3@" "@4@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (pkgs.ghq)
        (gitleaksRelPath)
        (gitleaksConfig)
        (gitleaksRelPath)
        (gitleaksConfig)
      ]
    ) (builtins.readFile ./gitleaksConfig.sh)
  );
}
