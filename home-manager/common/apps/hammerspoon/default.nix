{
  config,
  lib,
  pkgs,
  ...
}:
let
  version = (import ./gui.nix).targets.aarch64-darwin.version;
  zipUrl = "https://github.com/Hammerspoon/hammerspoon/releases/download/${version}/Hammerspoon-${version}.zip";
  zipSha256 = "11bb1c90faf5427f37c7bd4fe7eab9774ae43e1d5cb020c5b3088dac32849efa";
  hammerspoon = pkgs.callPackage ./package.nix { inherit version zipUrl zipSha256; };
in
{
  targets.darwin.defaults."org.hammerspoon.Hammerspoon" = {
    MJConfigFile = "${config.xdg.configHome}/hammerspoon/init.lua";
  };

  xdg.configFile."hammerspoon/init.lua".source = ./init.lua;
  xdg.configFile."hammerspoon/window.lua".source = ./window.lua;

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
