{
  pkgs,
  lib,
  ...
}:
{
  home.packages = [ pkgs._1password-cli ];

  home.activation.copy1Password = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@_1password-gui@" ] (map (import ../../../../lib/coerce-string.nix) [
      (pkgs._1password-gui)
    ]) (builtins.readFile ./copy1Password.sh)
  );
}
