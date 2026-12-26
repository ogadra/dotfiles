{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  fill = import ../../../../lib/fill.nix;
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
      fill ./installDiscord.sh
        [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" ]
        [
          (config.xdg.stateHome)
          (version)
          (dmgUrl)
          (dmgSha256)
        ]
    )
  );
}
