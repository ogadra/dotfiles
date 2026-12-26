{
  config,
  pkgs,
  username,
  ...
}:
{
  networking.hostName = "umbreon";
  # 8 threads
  nix.settings.cores = 8;

  system.activationScripts.nix-gc.text = builtins.replaceStrings [ "@nixPackage@" ] (map
    (import ../../lib/coerce-string.nix)
    [
      (config.nix.package)
    ]
  ) (builtins.readFile ./nix-gc.sh);

  services.openssh.enable = true;

  # UHD 730 is iHD
  hardware.graphics = {
    enable = true;
    extraPackages = [ pkgs.intel-media-driver ];
  };

  # default is closed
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
    ./hardware-configuration.nix
    ../../nixos/settings/virtualization/docker.nix
  ];

  home-manager.users.${username} = import ../../home-manager/profiles/umbreon;
}
