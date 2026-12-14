{ config, ... }:
{
  security.sudo.extraConfig = builtins.replaceStrings [ "@0@" ] (map
    (import ../../lib/coerce-string.nix)
    [
      (config.system.primaryUser)
    ]
  ) (builtins.readFile ./sudo-extra.conf);
}
