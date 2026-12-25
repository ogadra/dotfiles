{
  config,
  lib,
  pkgs,
  ...
}:
let
  fill = import ../../../../lib/fill.nix;
  hammerspoon = (import ./gui.nix).targets.aarch64-darwin.package { inherit pkgs; };
in
{
  targets.darwin.defaults."org.hammerspoon.Hammerspoon" = {
    MJConfigFile = "${config.xdg.configHome}/hammerspoon/init.lua";
  };

  xdg.configFile."hammerspoon/init.lua".source = ./init.lua;
  xdg.configFile."hammerspoon/window.lua".source = ./window.lua;
  xdg.configFile."hammerspoon/capslock.lua".source = ./capslock.lua;

  home.activation.copyHammerspoon = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    fill ./copyHammerspoon.sh
      [ "@stateHome@" "@version@" "@hammerspoon@" ]
      [
        (config.xdg.stateHome)
        (hammerspoon.version)
        (hammerspoon)
      ]
  );
}
