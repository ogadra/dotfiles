{ pkgs, ... }:
let
  # Alt+V paste, which xremap turns into Ctrl+V; 56=Alt and 47=V
  cliphist-paste = pkgs.writeScriptBin "cliphist-paste" (
    builtins.replaceStrings [ "@bash@" ] (map (import ../../../lib/coerce-string.nix) [
      (pkgs.bash)
    ]) (builtins.readFile ./paste.sh)
  );
in
{
  home.packages = [
    pkgs.cliphist
    pkgs.ydotool
    cliphist-paste
  ];

  # Autostart cliphist to watch clipboard
  xdg.configFile."autostart/cliphist.desktop".source = ./cliphist.desktop;

  # Desktop entry for cliphist menu (used by KDE global shortcut)
  xdg.dataFile."applications/cliphist-menu.desktop".source = ./cliphist-menu.desktop;
}
