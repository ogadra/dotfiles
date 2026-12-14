{ config, ... }:
{
  security.sudo.extraConfig = builtins.replaceStrings [ "@primaryUser@" ] (map
    (import ../../lib/coerce-string.nix)
    [
      (config.system.primaryUser)
    ]
  ) (builtins.readFile ./sudo-extra.conf);
}
