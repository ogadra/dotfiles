{ pkgs, ... }:
let
  nerv = import ../../../theme/nerv.nix;
in
{
  xdg.configFile."wezterm/focus.lua".source = pkgs.replaceVars ./focus.lua {
    inherit (nerv.unfocused)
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
