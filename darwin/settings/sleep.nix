{ config, ... }:
let
  fill = import ../../lib/fill.nix;
in
{
  security.sudo.extraConfig =
    fill ./sudo-extra.conf
      [ "@primaryUser@" ]
      [
        (config.system.primaryUser)
      ];
}
