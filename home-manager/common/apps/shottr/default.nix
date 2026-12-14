{ config, lib, ... }:
let
  version = (import ./gui.nix).targets.aarch64-darwin.version;
  dmgUrl = "https://shottr.cc/dl/Shottr-${version}.dmg";
  dmgSha256 = "0bfd797dbcfec52a5e122b50062ad6b954847fe3b53d676c05ac4361f50ce5b3";
in
{
  home.activation.installShottr = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (config.xdg.stateHome)
        (version)
        (dmgUrl)
        (dmgSha256)
      ]
    ) (builtins.readFile ./installShottr.sh)
  );
}
