{ config, username, ... }:
{
  boot.extraModulePackages = [ config.boot.kernelPackages.v4l2loopback ];
  boot.kernelModules = [ "v4l2loopback" ];
  boot.extraModprobeConfig = builtins.readFile ./v4l2loopback.conf;

  users.users.${username}.extraGroups = [ "video" ];
}
