{ pkgs, ... }:
let
  nerv = import ../../../theme/nerv.nix;
in
{
  xdg.configFile."wezterm/color.lua".source = pkgs.replaceVars ./color.lua {
    inherit (nerv.focused)
      black
      blue
      deepBlack
      dimOrange
      green
      orange
      purple
      red
      teal
      white
      ;
  };
}
