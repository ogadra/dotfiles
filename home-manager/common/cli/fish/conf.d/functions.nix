{ pkgs, ... }:
{
  home.file.".config/fish/sounds/done.mp3".source = ../../../sounds/stop.mp3;

  programs.fish.interactiveShellInit =
    builtins.replaceStrings
      [ "@0@" ]
      [ (if pkgs.stdenv.hostPlatform.isLinux then "wl-copy" else "pbcopy") ]
      (builtins.readFile ./interactiveShellInit.fish);
}
