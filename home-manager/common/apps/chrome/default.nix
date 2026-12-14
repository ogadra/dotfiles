{ pkgs, lib, ... }:
{
  home.packages = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [ pkgs.google-chrome ];

  home.activation.copyGoogleChrome = lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
    lib.hm.dag.entryAfter [ "writeBoundary" ] (
      builtins.replaceStrings [ "@google-chrome@" ] (map (import ../../../../lib/coerce-string.nix) [
        (pkgs.google-chrome)
      ]) (builtins.readFile ./copyGoogleChrome.sh)
    )
  );
}
