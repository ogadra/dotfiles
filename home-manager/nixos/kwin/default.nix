{ inputs, ... }:
{
  imports = [
    inputs.plasma-manager.homeModules.plasma-manager
    ./inputmethod.nix
    ./powerdevil.nix
    ./session.nix
    ./shortcuts
  ];

  programs.plasma.enable = true;

  xdg.configFile."kwinrc".source = ./kwinrc;
}
