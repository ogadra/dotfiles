{
  config,
  lib,
  pkgs,
  ...
}:
let
  version = "1.1.1";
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
    builtins.replaceStrings [ "@0@" "@1@" "@2@" "@3@" ] (map (import ../../../../lib/coerce-string.nix)
      [
        (config.xdg.stateHome)
        (hammerspoon.version)
        (hammerspoon)
        (hammerspoon.version)
      ]
    ) (builtins.readFile ./copyHammerspoon.sh)
  );
}
