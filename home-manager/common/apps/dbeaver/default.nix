{ config, lib, ... }:
let
  darwin = (import ./gui.nix).targets.aarch64-darwin;
  version = darwin.version;
  dmgUrl = darwin.url;
  dmgSha256 = darwin.sha256;
in
{
  home.activation.installDBeaver = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (config.xdg.stateHome)
        (version)
        (dmgUrl)
        (dmgSha256)
      ]
    ) (builtins.readFile ./installDBeaver.sh)
  );
}
