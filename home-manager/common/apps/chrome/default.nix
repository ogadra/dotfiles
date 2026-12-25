{ pkgs, lib, ... }:
let
  fill = import ../../../../lib/fill.nix;
  chrome = (import ./gui.nix).targets.${pkgs.stdenv.hostPlatform.system}.package { inherit pkgs; };
in
{
  home.packages = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [ chrome ];

  home.activation.copyGoogleChrome = lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
    lib.hm.dag.entryAfter [ "writeBoundary" ] (
      fill ./copyGoogleChrome.sh
        [ "@google-chrome@" ]
        [
          (chrome)
        ]
    )
  );
}
