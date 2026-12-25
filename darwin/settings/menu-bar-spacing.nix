{ config, lib, ... }:
let
  user = lib.escapeShellArg config.system.primaryUser;
in
{
  # Third-party menu bar icons, in points. 16 is the default gap, 4 is the chosen gap, and 0 is the floor. macOS's own icons ignore both keys, which are read only from the current-host global domain.
  system.activationScripts.postActivation.text = builtins.replaceStrings [ "@user@" ] (map
    (import ../../lib/coerce-string.nix)
    [
      (user)
    ]
  ) (builtins.readFile ./menu-bar-spacing.sh);
}
