{ config, ... }:
let
  fill = import ../../lib/fill.nix;
in
{
  networking.hostName = "wormadam";
  nix.settings.cores = 6;

  system.activationScripts.postActivation.text =
    fill ./post-activation.sh
      [ "@nixPackage@" ]
      [
        (config.nix.package)
      ];
}
