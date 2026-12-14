{ pkgs, ... }:
{
  home.file.".config/fish/sounds/done.mp3".source = ../../../sounds/stop.mp3;

  programs.fish.interactiveShellInit = builtins.replaceStrings [ "@clipboard@" ] (map
    (import ../../../../../lib/coerce-string.nix)
    [
      (if pkgs.stdenv.hostPlatform.isLinux then "wl-copy" else "pbcopy")
    ]
  ) (builtins.readFile ./interactiveShellInit.fish);
}
