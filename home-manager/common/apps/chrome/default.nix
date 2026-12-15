{ pkgs, lib, ... }:
let
  chrome = (import ./gui.nix).targets.${pkgs.stdenv.hostPlatform.system}.package { inherit pkgs; };
in
{
  home.packages = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [ chrome ];

  home.activation.copyGoogleChrome = lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
    lib.hm.dag.entryAfter [ "writeBoundary" ] (
      builtins.replaceStrings [ "@google-chrome@" ] (map (import ../../../../lib/coerce-string.nix) [
        (chrome)
      ]) (builtins.readFile ./copyGoogleChrome.sh)
    )
  );
}
