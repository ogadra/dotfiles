{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  gui = import ./gui.nix;
  version = gui.targets.aarch64-darwin.version;
  dmgUrl = gui.targets.aarch64-darwin.url;
  dmgSha256 = gui.targets.aarch64-darwin.sha256;
in
{
  home.packages = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [
    (gui.targets.x86_64-linux.package { inherit inputs; })
  ];

  home.activation.installDiscord = lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) (
    lib.hm.dag.entryAfter [ "writeBoundary" ] (
      builtins.replaceStrings [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" ] (map
        (import ../../../../lib/coerce-string.nix)
        [
          (config.xdg.stateHome)
          (version)
          (dmgUrl)
          (dmgSha256)
        ]
      ) (builtins.readFile ./installDiscord.sh)
    )
  );
}
