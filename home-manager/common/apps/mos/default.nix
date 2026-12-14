{ config, lib, ... }:
let
  darwin = (import ./gui.nix).targets.aarch64-darwin;
  version = darwin.version;
  zipUrl = darwin.url;
  zipSha256 = darwin.sha256;
in
{
  targets.darwin.defaults."com.caldis.Mos" = {
    smooth = true; # Smooth scrolling
    reverse = false; # Natural scroll direction
    duration = 3.9; # Length of the scroll animation
    speed = 3; # Scroll speed
    step = 35; # Distance covered per step
    precision = 1; # Precision scrolling
    dash = 0; # Accelerated scrolling
    toggle = 0; # Key that suspends smooth scrolling
    block = 0; # Blocklist mode
    allowlist = false; # Allowlist mode
    hideStatusItem = false; # Hide the menu bar icon
    optionsExist = "optionsExist"; # Flag Mos reads as having been configured
  };

  home.activation.installMos = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@stateHome@" "@version@" "@zipUrl@" "@zipSha256@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (config.xdg.stateHome)
        (version)
        (zipUrl)
        (zipSha256)
      ]
    ) (builtins.readFile ./installMos.sh)
  );
}
