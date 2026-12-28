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
    extraSetFlags = [ "--netfilter-mode=nodivert" ];
  };

  systemd.services.tailscaled-set = {
    wantedBy = [ "multi-user.target" ];
    serviceConfig.RemainAfterExit = true;
  };

  imports = [
    ./disko.nix
    ./hardware-configuration.nix
    ../../nixos/settings/virtualization/docker.nix
  ];

  home-manager.users.${username} = import ../../home-manager/profiles/umbreon;
}
