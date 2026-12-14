{
  pkgs,
  lib,
  ...
}:
{
  home.packages = [ pkgs._1password-cli ];

  home.activation.copy1Password = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@0@" ] (map (import ../../../../lib/coerce-string.nix) [
      (pkgs._1password-gui)
    ]) (builtins.readFile ./copy1Password.sh)
  );
}
