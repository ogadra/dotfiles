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
  dmgUrl = "https://stable.dl2.discordapp.net/distro/app/stable/osx/universal/${version}/Discord.dmg";
  dmgSha256 = "38617824808249eecce6377d6e467936bf695f62662dbcf372e95c930a7b7e4d";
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
