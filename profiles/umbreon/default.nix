{
  config,
  inputs,
  pkgs,
  username,
  ...
}:
let
  fill = import ../../lib/fill.nix;
in
{
  networking.hostName = "umbreon";
  nix.settings.cores = 8;

  system.activationScripts.nix-gc.text =
    fill ./nix-gc.sh
      [ "@nixPackage@" ]
      [
        (config.nix.package)
      ];

  services.openssh.enable = true;
  users.users.${username}.openssh.authorizedKeys.keyFiles = [ inputs.ogadra-keys ];

  hardware.graphics = {
    enable = true;
    extraPackages = [ pkgs.intel-media-driver ];
  };

  services.tailscale = {
    enable = true;
    openFirewall = true;
  };

  services.samba = {
    enable = true;
    openFirewall = true;
    settings = {
      global = {
        workgroup = "WORKGROUP";
        "server string" = "umbreon";
        "server role" = "standalone server";
        "map to guest" = "bad user";
        "usershare allow guests" = "yes";
      };
      ogadra = {
        path = "/home/ogadra";
        writable = "yes";
        "create mask" = "0766";
        "force user" = "ogadra";
      };
      nas = {
        path = "/mnt/hdd1-nas-hdd";
        writable = "yes";
        "create mask" = "0766";
        "force user" = "ogadra";
      };
    };
  };

  imports = [
    ./disko.nix
    ./hardware-configuration.nix
    ../../nixos/settings/virtualization/docker.nix
  ];

  home-manager.users.${username} = import ../../home-manager/profiles/umbreon;
}
