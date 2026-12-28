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
  users.users.${username} = {
    openssh.authorizedKeys.keyFiles = [ inputs.ogadra-keys ];
    openssh.authorizedKeys.keys = [
      "ecdsa-sha2-nistp384 AAAAE2VjZHNhLXNoYTItbmlzdHAzODQAAAAIbmlzdHAzODQAAABhBFI6tUtpDj5rgj4hR81G8wxoTOHIhJYyYKrCJndEzZuWid2zdRPk3sqk788d4PDAWYRWWJYO2ijWJY7czUIXojP7Un3w4I2eUZws6oyk7WksWUUovj632le/Hq2HDJNsIg== muse-target"
    ];
    shell = pkgs.fish;
  };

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

  networking.firewall = {
    extraCommands = ''
      iptables -N DOCKER-USER 2>/dev/null || true
      iptables -D DOCKER-USER -i tailscale0 -m conntrack --ctstate NEW -j DROP 2>/dev/null || true
      iptables -I DOCKER-USER -i tailscale0 -m conntrack --ctstate NEW -j DROP
    '';
    extraStopCommands = ''
      iptables -D DOCKER-USER -i tailscale0 -m conntrack --ctstate NEW -j DROP 2>/dev/null || true
    '';
  };

  imports = [
    ./disko.nix
    ./hardware-configuration.nix
    ../../nixos/settings/shell/fish.nix
    ../../nixos/settings/virtualization/docker.nix
  ];

  home-manager.users.${username} = import ../../home-manager/profiles/umbreon;
}
