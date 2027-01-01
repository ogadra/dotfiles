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

  services.openssh = {
    enable = true;
    hostKeys = [
      {
        type = "ecdsa";
        bits = 521;
        path = "/etc/ssh/ssh_host_ecdsa_key";
      }
    ];
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };
  users.users.${username} = {
    openssh.authorizedKeys.keyFiles = [ inputs.ogadra-keys ];
    openssh.authorizedKeys.keys = [
      ''restrict,from="100.103.219.19" ecdsa-sha2-nistp521 AAAAE2VjZHNhLXNoYTItbmlzdHA1MjEAAAAIbmlzdHA1MjEAAACFBAAmLF4BorqEg5klBfcQHla50jG2HmijMRS6wGzOHA2MMHcNlafIAbVJ2N81szC2f76vMeNH8rf96qLMcXzCjB9UBgF6jLGhzeKsthDVNgTvotrnXzEafxFVCiZ7Cs+GFTHJWC9u68cupjJEa0ry1fgzsmjzP9xCSwS2tclyQgxnFhhmcQ== muse-target''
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
    extraCommands = builtins.readFile ./firewall-start.sh;
    extraStopCommands = builtins.readFile ./firewall-stop.sh;
  };

  imports = [
    ./disko.nix
    ./hardware-configuration.nix
    ../../nixos/settings/shell/fish.nix
    ../../nixos/settings/virtualization/docker.nix
  ];

  home-manager.users.${username} = import ../../home-manager/profiles/umbreon;
}
