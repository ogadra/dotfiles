{ config, lib, ... }:
let
  fill = import ../../../../lib/fill.nix;
  darwin = (import ./gui.nix).targets.aarch64-darwin;
  version = darwin.version;
  dmgUrl = darwin.url;
  dmgSha256 = darwin.sha256;
in
{
  home.activation.installShottr = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    fill ./installShottr.sh
      [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" ]
      [
        (config.xdg.stateHome)
        (version)
        (dmgUrl)
        (dmgSha256)
      ]
  );
}
