{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  discordPkgs = import inputs.nixpkgs-discord {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
  version = "0.0.424";
  dmgUrl = "https://stable.dl2.discordapp.net/distro/app/stable/osx/universal/${version}/Discord.dmg";
  dmgSha256 = "38617824808249eecce6377d6e467936bf695f62662dbcf372e95c930a7b7e4d";
in
{
  home.packages = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [ discordPkgs.discord ];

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
