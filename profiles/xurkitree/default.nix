{
  config,
  inputs,
  pkgs,
  username,
  ...
}:
let
  fill = import ../../lib/fill.nix;
  # Desktop
  desktopSettings = [
    ../../nixos/settings/desktop/plasma.nix
    ../../nixos/settings/desktop/fonts.nix
    ../../nixos/settings/desktop/i18n.nix
  ];

  # Hardware; bisharp's audio.nix and thunderbolt.nix are ThinkPad-specific, so a desktop skips them
  hardwareSettings = [
    ../../nixos/settings/hardware/bluetooth.nix
    ../../nixos/settings/hardware/nvidia.nix
  ];

  # Nix-ld
  nixLdSettings = [
    ../../nixos/settings/nix-ld/default.nix
  ];

  # Power
  powerSettings = [
    ../../nixos/settings/power
  ];

  # Programs
  programsSettings = [
    ../../nixos/settings/programs/1password.nix
    ../../nixos/settings/programs/comfyui.nix
    ../../nixos/settings/programs/obs.nix
    ../../nixos/settings/programs/steam.nix
    ../../nixos/settings/programs/strata.nix
  ];

  # Shell
  shellSettings = [
    ../../nixos/settings/shell/fish.nix
    ../../nixos/settings/shell/zsh.nix
  ];

  # Virtualization
  virtualizationSettings = [
    ../../nixos/settings/virtualization/docker.nix
  ];
in
{
  networking.hostName = "xurkitree";
  nix.settings.cores = 20;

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
  };

  # Numlock accepts: on, off, none
  services.displayManager.sddm.settings.General.Numlock = "off";

  imports = [
    ./hardware-configuration.nix
    ./nix-archive.nix
  ]
  ++ desktopSettings
  ++ hardwareSettings
  ++ nixLdSettings
  ++ powerSettings
  ++ programsSettings
  ++ shellSettings
  ++ virtualizationSettings;

  home-manager.sharedModules = [
    inputs.xremap.homeManagerModules.default
  ];
  home-manager.users.${username} = import ../../home-manager/profiles/xurkitree;

  # TODO: split file for xremap settings
  hardware.uinput.enable = true;
  services.udev.extraRules = builtins.readFile ./input.rules;

  users.users.${username} = {
    extraGroups = [
      "input"
      "uinput"
    ];
    openssh.authorizedKeys.keyFiles = [ inputs.ogadra-keys ];
    openssh.authorizedKeys.keys = [
      "ecdsa-sha2-nistp521 AAAAE2VjZHNhLXNoYTItbmlzdHA1MjEAAAAIbmlzdHA1MjEAAACFBAH8dRpTuV2TAqxvdF9jUkv0FT1An5ESrHeZVQa2XfuiiLsn0cR9a285gJcHNKRn9ebWnjdHNaBIxox3qntpKNpPPgF5CtuSDyhrdCJs5CPT3zFotyNxDVKJPAeGpXU7B1GmYzyZA36FWCkNnExZQ3S1AMfGo+lQC4luILA3OowTIhOPLA== rotom"
    ];
  };
}
