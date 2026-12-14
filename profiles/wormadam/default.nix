{ config, ... }:
{
  networking.hostName = "wormadam";
  nix.settings.cores = 6;

  system.activationScripts.postActivation.text =
    builtins.replaceStrings [ "@0@" ] [ (config.nix.package) ]
      (builtins.readFile ./post-activation.sh);
}
