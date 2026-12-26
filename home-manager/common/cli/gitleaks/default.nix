{
  config,
  lib,
  pkgs,
  ...
}:
let
  fill = import ../../../../lib/fill.nix;
  gitleaksConfig = "${config.xdg.configHome}/gitleaks/gitleaks.toml";
  gitleaksRelPath = "github.com/ogadra/dotfiles/data/gitleaks.toml";
in
{
  home.packages = [ pkgs.gitleaks ];

  home.sessionVariables.GITLEAKS_CONFIG = gitleaksConfig;

  home.activation.gitleaksConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    fill ./gitleaksConfig.sh
      [ "@ghq@" "@gitleaksRelPath@" "@gitleaksConfig@" ]
      [
        (pkgs.ghq)
        (gitleaksRelPath)
        (gitleaksConfig)
      ]
  );
}
