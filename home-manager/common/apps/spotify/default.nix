{ pkgs, ... }:
let
  spotify = (import ./gui.nix).targets.${pkgs.stdenv.hostPlatform.system}.package { inherit pkgs; };
in
{
  home.packages = [
    spotify
  ];
}
