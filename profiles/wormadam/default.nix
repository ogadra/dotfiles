{ config, ... }:
{
  networking.hostName = "wormadam";
  nix.settings.cores = 6;

  system.activationScripts.postActivation.text = builtins.replaceStrings [ "@nixPackage@" ] (map
    (import ../../lib/coerce-string.nix)
    [
      (config.nix.package)
    ]
  ) (builtins.readFile ./post-activation.sh);
}
