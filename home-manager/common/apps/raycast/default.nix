{ config, lib, ... }:
let
  version = "2.14.1.0";
  build = "c0761b27cf";
  dmgUrl = "https://x-r2.raycast-releases.com/Raycast_${version}_${build}_arm64.dmg";
  dmgSha256 = "a043158c0f68c53104ae486a45f7b2752e3899be661cbd046ee488b02e3e341c";
in
{
  home.activation.installRaycast = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (config.xdg.stateHome)
        (version)
        (dmgUrl)
        (dmgSha256)
      ]
    ) (builtins.readFile ./installRaycast.sh)
  );
}
