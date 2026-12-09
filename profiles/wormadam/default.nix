{ config, ... }:
{
  networking.hostName = "wormadam";
  nix.settings.cores = 6;

  system.activationScripts.postActivation.text = ''
    ${config.nix.package}/bin/nix-collect-garbage --delete-older-than 1d
    /usr/bin/pmset -a disablesleep 1
  '';
}
