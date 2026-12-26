{ pkgs, ... }:
let
  fill = import ../../../../../lib/fill.nix;
in
{
  home.file.".config/fish/sounds/done.mp3".source = ../../../sounds/stop.mp3;

  programs.fish.interactiveShellInit =
    fill ./interactiveShellInit.fish
      [ "@clipboard@" ]
      [
        (if pkgs.stdenv.hostPlatform.isLinux then "wl-copy" else "pbcopy")
      ];
}
