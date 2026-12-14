{ config, ... }:
{
  security.sudo.extraConfig = builtins.replaceStrings [ "@0@" ] [ (config.system.primaryUser) ] (
    builtins.readFile ./sudo-extra.conf
  );
}
