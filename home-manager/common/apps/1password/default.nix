{
  pkgs,
  lib,
  ...
}:
let
  passwordGui = (import ./gui.nix).targets.${pkgs.stdenv.hostPlatform.system}.package {
    inherit pkgs;
  };
in
{
  home.packages = [ pkgs._1password-cli ];

  home.activation.copy1Password = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@_1password-gui@" ] (map (import ../../../../lib/coerce-string.nix) [
      (passwordGui)
    ]) (builtins.readFile ./copy1Password.sh)
  );
}
