{
  config,
  inputs,
  pkgs,
  username,
  ...
}:
let
  # Desktop
  desktopSettings = [
    ../../nixos/settings/desktop/plasma.nix
    ../../nixos/settings/desktop/fonts.nix
    ../../nixos/settings/desktop/i18n.nix
  ];

  # Hardware
  hardwareSettings = [
    ../../nixos/settings/hardware/audio.nix
    ../../nixos/settings/hardware/thunderbolt.nix
  ];

  # Network
  networkSettings = [
    ../../nixos/settings/network/arp.nix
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
    ../../nixos/settings/programs/obs.nix
    ../../nixos/settings/programs/steam.nix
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
  networking.hostName = "bisharp";
  nix.settings.cores = 16;

  system.activationScripts.nix-gc.text = builtins.replaceStrings [ "@nixPackage@" ] (map
    (import ../../lib/coerce-string.nix)
    [
      (config.nix.package)
    ]
  ) (builtins.readFile ./nix-gc.sh);

  imports = [
    ./hardware-configuration.nix
  ]
  ++ desktopSettings
  ++ hardwareSettings
  ++ networkSettings
  ++ nixLdSettings
  ++ powerSettings
  ++ programsSettings
  ++ shellSettings
  ++ virtualizationSettings;

  home-manager.sharedModules = [
    inputs.xremap.homeManagerModules.default
  ];
  home-manager.users.${username} = import ../../home-manager/profiles/bisharp;

  # TODO: split file for xremap settings
  hardware.uinput.enable = true;
  services.udev.extraRules = builtins.readFile ./input.rules;

  users.users.${username}.extraGroups = [
    "input"
    "uinput"
  ];
}
