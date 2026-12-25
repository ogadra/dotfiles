{
  config,
  lib,
  pkgs,
  ...
}:
let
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
    builtins.replaceStrings [ "@stateHome@" "@version@" "@hammerspoon@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (config.xdg.stateHome)
        (hammerspoon.version)
        (hammerspoon)
      ]
    ) (builtins.readFile ./copyHammerspoon.sh)
  );
}
