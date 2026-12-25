{ config, lib, ... }:
let
  user = lib.escapeShellArg config.system.primaryUser;
in
{
  # macOS's own menu bar icons ignore both keys, and AppKit reads them only from the current-host global domain.
  system.activationScripts.postActivation.text = builtins.replaceStrings [ "@user@" ] (map
    (import ../../lib/coerce-string.nix)
    [
      (user)
    ]
  ) (builtins.readFile ./menu-bar-spacing.sh);
}
